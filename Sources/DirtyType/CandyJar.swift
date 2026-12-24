import AppKit
import Combine
import SwiftUI

/// Candy Jar: words drop toward a jar. Type a word to catch it; each catch fills the jar.
/// A word that reaches the jar without being typed costs a heart.
@MainActor
final class JarGame: ObservableObject {
    struct Drop: Identifiable {
        let id = UUID()
        let text: String
        let x: CGFloat
        var y: CGFloat = -0.06
        let speed: CGFloat
        let color: Color
        var caughtAt: Date?
    }

    enum Phase { case ready, playing, over }

    @Published var drops: [Drop] = []
    @Published var phase: Phase = .ready
    @Published var fill = 0          // 0...jarGoal; a full jar means a level up
    @Published var score = 0
    @Published var lives = 3
    @Published var level = 1
    @Published var typed = ""
    @Published var bonk: CGFloat = 0
    @Published var paused = false

    let jarGoal = 8
    private var spawnClock = 0.0
    private var caught = 0
    private var ease = 1.0   // slower rain for slower fingers
    private let colors: [Color] = [Clay.lime, Clay.sun, Clay.coral, Clay.sky, Clay.lilac, Clay.mint]
    private static let words = ["candy", "sweet", "lolly", "gummy", "jelly", "toffee", "lemon", "cherry", "mint", "fudge",
                                "sugar", "honey", "marshmallow", "lollipop", "chocolate", "caramel", "peppermint", "liquorice"]

    func start() {
        drops = []; fill = 0; score = 0; lives = 3; level = 1; typed = ""; caught = 0; spawnClock = 0.5; paused = false
        ease = min(1.2, max(0.4, GamePace.wpm / 25))
        phase = .playing
        SoundFX.shared.play(.whoosh)
    }

    private func word() -> String {
        let pool = level < 3 ? Array(Self.words.prefix(10)) : Self.words
        let onScreen = Set(drops.map(\.text))
        return pool.filter { !onScreen.contains($0) }.randomElement() ?? "candy"
    }

    func step(_ dt: Double) {
        guard phase == .playing, !paused else { return }
        spawnClock -= dt
        if spawnClock <= 0 {
            let fall = (0.085 + 0.012 * CGFloat(level - 1)) * CGFloat(max(0.6, ease))
            drops.append(Drop(text: word(), x: CGFloat.random(in: 0.1...0.9),
                              speed: fall * CGFloat.random(in: 0.9...1.12), color: colors.randomElement() ?? Clay.sky))
            spawnClock = max(1.0, 2.4 - 0.2 * Double(level - 1)) / ease
        }
        for i in drops.indices where drops[i].caughtAt == nil { drops[i].y += drops[i].speed * CGFloat(dt) }
        let missed = drops.filter { $0.caughtAt == nil && $0.y >= 1 }
        if !missed.isEmpty {
            drops.removeAll { d in missed.contains { $0.id == d.id } }
            lives -= missed.count
            bonk = 1
            withAnimation(.easeOut(duration: 0.5)) { bonk = 0 }
            SoundFX.shared.play(.ouch)
            if lives <= 0 { phase = .over; SoundFX.shared.play(.gameOver) }
        }
        let now = Date()
        drops.removeAll { if let t = $0.caughtAt { return now.timeIntervalSince(t) > 0.5 } else { return false } }
    }

    func input(_ text: String) {
        guard phase == .playing, !paused else { return }
        let lower = text.lowercased()
        guard !lower.isEmpty else { typed = ""; return }
        let live = drops.filter { $0.caughtAt == nil }
        if let hit = live.filter({ $0.text == lower }).max(by: { $0.y < $1.y }) {
            catchDrop(hit)
            typed = ""
        } else if live.contains(where: { $0.text.hasPrefix(lower) }) {
            typed = lower
            SoundFX.shared.play(lower.count % 2 == 0 ? .key : .keyAlt)
        } else {
            typed = ""
            SoundFX.shared.play(.wrong)
        }
    }

    private func catchDrop(_ drop: Drop) {
        if let i = drops.firstIndex(where: { $0.id == drop.id }) { drops[i].caughtAt = Date() }
        caught += 1
        score += drop.text.count * 4 + min(caught, 12)
        SoundFX.shared.play(.coin)
        fill += 1
        if fill >= jarGoal {
            fill = 0
            level += 1
            SoundFX.shared.play(.levelUp)
        }
    }
}

struct CandyJarView: View {
    let onBack: () -> Void
    @StateObject private var game = JarGame()
    @EnvironmentObject private var rewards: Rewards
    @EnvironmentObject private var progress: LearnProgress
    @State private var field = ""
    @State private var finished = false
    @FocusState private var focused: Bool
    private let timer = Timer.publish(every: 1.0 / 30.0, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            KidMeadow()
            VStack(spacing: 0) {
                header
                field2
            }
            if game.phase == .ready { overlay(title: "Candy Jar", text: "Type the words. Fill the jar!", button: "Start") }
            if game.phase == .over { gameOver }
            if game.paused && game.phase == .playing { PauseCard(onResume: resume) }
        }
        .foregroundStyle(.white)
        .onReceive(timer) { _ in game.step(1.0 / 30.0) }
        .onLeaveApp(pauseGame)
        .onChange(of: field) { _, new in game.input(new); if game.typed.isEmpty { field = "" } }
        .onChange(of: game.phase) { _, phase in
            if phase == .over && !finished {
                finished = true
                rewards.recordGame("jar", score: game.score, title: "Candy Jar")
                rewards.evaluate(progress: progress)
            }
            if phase == .playing { finished = false; field = ""; focused = true }
        }
        .onAppear { focused = true }
    }

    private func pauseGame() {
        guard game.phase == .playing else { return }
        game.paused = true
    }

    private func resume() {
        game.paused = false
        DispatchQueue.main.async { focused = true }
    }

    private var header: some View {
        HStack(spacing: 14) {
            Button(action: onBack) {
                Text("← Games").font(.system(size: 15, weight: .semibold, design: .rounded))
                    .padding(.horizontal, 18).padding(.vertical, 9)
                    .background(.white.opacity(0.92), in: Capsule()).foregroundStyle(Clay.ink)
            }.buttonStyle(ClayPress())
            Spacer()
            stat("SCORE", "\(game.score)")
            stat("LEVEL", "\(game.level)")
            HStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { i in
                    Image(systemName: i < game.lives ? "heart.fill" : "heart")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(i < game.lives ? Clay.coral : Clay.ink.opacity(0.25))
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 8).background(.white.opacity(0.92), in: Capsule())
            PauseButton(action: pauseGame).disabled(game.phase != .playing || game.paused)
            AudioControls()
        }
        .padding(.horizontal, 28).padding(.top, 20)
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(spacing: 0) {
            Text(label).font(.system(size: 10, weight: .bold, design: .rounded)).tracking(1).opacity(0.6)
            Text(value).font(.kid(20)).monospacedDigit()
        }
        .foregroundStyle(Clay.ink).frame(minWidth: 70).padding(.vertical, 3)
        .background(.white.opacity(0.92), in: Capsule())
    }

    private var field2: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                ForEach(game.drops) { drop in
                    let live = drop.caughtAt == nil
                    bubble(drop)
                        .position(x: max(70, min(geo.size.width - 70, drop.x * geo.size.width)),
                                  y: drop.y * (geo.size.height - 300) + 27)
                        .opacity(live ? 1 : 0)
                        .scaleEffect(live ? 1 : 0.4)
                        .animation(.easeIn(duration: 0.35), value: live)
                }
                jar
                    .position(x: geo.size.width / 2, y: geo.size.height - 200)
                VStack {
                    Spacer()
                    typedBar.padding(.bottom, 24)
                }
                .frame(maxWidth: .infinity)
                TextField("", text: $field).textFieldStyle(.plain).opacity(0.01).frame(width: 2, height: 2)
                    .focused($focused).disabled(game.phase != .playing || game.paused)
            }
            .overlay(Color(red: 1, green: 0.3, blue: 0.3).opacity(0.25 * game.bonk).allowsHitTesting(false))
            .contentShape(Rectangle())
            .onTapGesture { focused = true }
        }
    }

    private func bubble(_ drop: JarGame.Drop) -> some View {
        let typed = game.typed
        let match = !typed.isEmpty && drop.text.hasPrefix(typed)
        return HStack(spacing: 0) {
            Text(match ? String(drop.text.prefix(typed.count)) : "").foregroundStyle(Clay.ink.opacity(0.35))
            Text(match ? String(drop.text.dropFirst(typed.count)) : drop.text).foregroundStyle(Clay.ink)
        }
        .font(.system(size: 26, weight: .heavy, design: .rounded))
        .padding(.horizontal, 22).padding(.vertical, 10)
        .background(Capsule().fill(drop.color).shadow(color: drop.color.tinted(-0.45), radius: 0, y: 5))
        .overlay(Capsule().stroke(.white.opacity(match ? 0.95 : 0.4), lineWidth: match ? 4 : 2))
    }

    /// The jar: every caught word drops in a wrapped candy.
    private var jar: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 40, style: .continuous).fill(.white.opacity(0.45))
                .overlay(RoundedRectangle(cornerRadius: 40, style: .continuous).stroke(.white, lineWidth: 7))
                .frame(width: 280, height: 176)
            VStack(spacing: 12) {
                ForEach([1, 0], id: \.self) { row in
                    HStack(spacing: 0) {
                        ForEach(0..<4, id: \.self) { col in
                            let i = row * 4 + col
                            let on = i < game.fill
                            Candy(color: CandyPalette.colors[i % CandyPalette.colors.count], size: 34)
                                .rotationEffect(.degrees([-14.0, 9, -6, 16][col]))
                                .opacity(on ? 1 : 0).offset(y: on ? 0 : -150)
                                .animation(.spring(response: 0.45, dampingFraction: 0.6), value: on)
                        }
                    }
                }
            }
            .padding(.top, 8)
            Capsule().fill(Clay.coral).overlay(Capsule().stroke(.white.opacity(0.6), lineWidth: 3))
                .frame(width: 226, height: 30).offset(y: -96)
        }
    }

    private var typedBar: some View {
        Text(game.typed.isEmpty ? "type the falling words" : game.typed)
            .font(.system(size: 28, weight: .bold, design: .rounded))
            .foregroundStyle(Clay.ink.opacity(game.typed.isEmpty ? 0.45 : 1))
            .padding(.horizontal, 30).padding(.vertical, 12)
            .background(Capsule().fill(.white.opacity(0.95)))
    }

    private func overlay(title: String, text: String, button: String) -> some View {
        ZStack {
            Color.black.opacity(0.28).ignoresSafeArea()
            VStack(spacing: 14) {
                WoollyMascot(size: 100)
                Text(title).font(.kid(46)).foregroundStyle(Clay.ink)
                Text(text).font(.system(size: 17, design: .rounded)).foregroundStyle(Clay.ink.opacity(0.75))
                    .multilineTextAlignment(.center).frame(maxWidth: 380)
                Button { game.start() } label: {
                    Text(button).font(.system(size: 20, weight: .bold, design: .rounded))
                        .padding(.horizontal, 40).padding(.vertical, 14)
                        .background(Clay.ink, in: Capsule()).foregroundStyle(Clay.lime)
                }
                .buttonStyle(ClayPress()).keyboardShortcut(.defaultAction)
            }
            .padding(34)
            .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Clay.cream).shadow(color: .black.opacity(0.25), radius: 20, y: 10))
        }
    }

    private var gameOver: some View {
        let best = rewards.bestScore("jar")
        return ZStack {
            Color.black.opacity(0.28).ignoresSafeArea()
            VStack(spacing: 12) {
                Text(game.score >= best && game.score > 0 ? "New best!" : "Yummy run!").font(.kid(46)).foregroundStyle(Clay.ink)
                Text("\(game.score)").font(.kid(80)).monospacedDigit().foregroundStyle(Clay.coral)
                Text("points  ·  level \(game.level)").font(.system(size: 16, weight: .bold, design: .rounded)).foregroundStyle(Clay.ink.opacity(0.6))
                HStack(spacing: 12) {
                    Button(action: onBack) {
                        Text("Back").font(.system(size: 17, weight: .bold, design: .rounded))
                            .padding(.horizontal, 26).padding(.vertical, 12).background(Clay.ink.opacity(0.1), in: Capsule()).foregroundStyle(Clay.ink)
                    }.buttonStyle(ClayPress())
                    Button { game.start() } label: {
                        Text("Play again").font(.system(size: 18, weight: .bold, design: .rounded))
                            .padding(.horizontal, 30).padding(.vertical, 13).background(Clay.ink, in: Capsule()).foregroundStyle(Clay.lime)
                    }.buttonStyle(ClayPress()).keyboardShortcut(.defaultAction)
                }
                .padding(.top, 8)
            }
            .padding(34)
            .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Clay.cream).shadow(color: .black.opacity(0.25), radius: 20, y: 10))
            if game.score > best && game.score > 0 { CandyRain(count: 28).allowsHitTesting(false) }
        }
    }
}
