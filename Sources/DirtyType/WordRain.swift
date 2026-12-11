import Combine
import AppKit
import SwiftUI

/// Word Rain: words fall from the clouds. Type a word to pop it before it lands.
@MainActor
final class RainGame: ObservableObject {
    struct Drop: Identifiable {
        let id = UUID()
        let text: String
        let x: CGFloat          // 0...1 across the field
        var y: CGFloat = -0.05  // 0 top ... 1 ground
        let speed: CGFloat
        let color: Color
        var poppedAt: Date?
    }

    enum Phase { case ready, playing, over }

    @Published var drops: [Drop] = []
    @Published var phase: Phase = .ready
    @Published var paused = false
    @Published var score = 0
    @Published var lives = 3
    @Published var level = 1
    @Published var typed = ""
    @Published var combo = 0
    @Published var splash: CGFloat = 0   // brief red flash when a drop lands

    private var spawnClock: Double = 0
    private var popped = 0
    private let colors: [Color] = [Clay.sky, Clay.lime, Clay.coral, Clay.sun, Clay.lilac, Clay.mint, Clay.tangerine]

    private static let easy = ["cat", "dog", "sun", "map", "hat", "bus", "pig", "cow", "red", "sky", "fun", "run", "jam", "box", "net", "pen", "cup", "bed", "fox", "kid"]
    private static let medium = ["tree", "frog", "jump", "star", "bird", "cake", "fish", "moon", "rain", "play", "goat", "lamp", "ball", "sand", "snow", "wind", "milk", "ship", "drum", "king"]
    private static let hard = ["rocket", "planet", "jungle", "castle", "dragon", "purple", "bridge", "pencil", "flower", "monkey", "rabbit", "turtle", "summer", "garden", "pirate", "wizard"]
    private static let tough = ["elephant", "keyboard", "adventure", "rainbow", "treasure", "umbrella", "butterfly", "mountain", "chocolate", "spaceship"]

    func start() {
        drops = []; score = 0; lives = 3; level = 1; typed = ""; combo = 0; popped = 0; spawnClock = 0.6
        paused = false
        phase = .playing
        SoundFX.shared.play(.whoosh)
    }

    private func word() -> String {
        let pool: [String]
        switch level {
        case 1...2: pool = Self.easy
        case 3...4: pool = Self.easy + Self.medium
        case 5...6: pool = Self.medium + Self.hard
        default: pool = Self.hard + Self.tough
        }
        let onScreen = Set(drops.map(\.text))
        return pool.filter { !onScreen.contains($0) }.randomElement() ?? pool.randomElement() ?? "cat"
    }

    func step(_ dt: Double) {
        guard phase == .playing, !paused else { return }
        spawnClock -= dt
        if spawnClock <= 0 {
            let fall = 0.075 + 0.012 * CGFloat(level - 1)
            drops.append(Drop(text: word(), x: CGFloat.random(in: 0.08...0.92),
                              speed: fall * CGFloat.random(in: 0.9...1.15), color: colors.randomElement() ?? Clay.sky))
            spawnClock = max(0.95, 2.5 - 0.17 * Double(level - 1))
        }
        for index in drops.indices where drops[index].poppedAt == nil {
            drops[index].y += drops[index].speed * CGFloat(dt)
        }
        // landed drops cost a heart
        let landed = drops.filter { $0.poppedAt == nil && $0.y >= 1 }
        if !landed.isEmpty {
            drops.removeAll { d in landed.contains { $0.id == d.id } }
            lives -= landed.count
            combo = 0
            typed = ""
            SoundFX.shared.play(.ouch)
            splash = 1
            withAnimation(.easeOut(duration: 0.5)) { splash = 0 }
            if lives <= 0 { phase = .over; SoundFX.shared.play(.gameOver) }
        }
        let now = Date()
        drops.removeAll { if let at = $0.poppedAt { return now.timeIntervalSince(at) > 0.4 } else { return false } }
    }

    /// Called whenever the typed text changes.
    func input(_ text: String) {
        guard phase == .playing, !paused else { return }
        let lower = text.lowercased()
        guard !lower.isEmpty else { typed = ""; return }
        let live = drops.filter { $0.poppedAt == nil }
        if let hit = live.filter({ $0.text == lower }).max(by: { $0.y < $1.y }) {
            pop(hit)
            typed = ""
        } else if live.contains(where: { $0.text.hasPrefix(lower) }) {
            typed = lower
            SoundFX.shared.play(lower.count % 2 == 0 ? .key : .keyAlt)
        } else {
            // not the start of any word: little wobble, start over
            typed = ""
            combo = 0
            SoundFX.shared.play(.wrong)
        }
    }

    private func pop(_ drop: Drop) {
        if let index = drops.firstIndex(where: { $0.id == drop.id }) { drops[index].poppedAt = Date() }
        combo += 1
        score += drop.text.count * 5 + min(combo, 10) * 2
        popped += 1
        SoundFX.shared.play(.pop)
        if combo > 0 && combo % 5 == 0 { SoundFX.shared.play(.star) }
        let newLevel = 1 + popped / 6
        if newLevel > level { level = newLevel; SoundFX.shared.play(.levelUp) }
    }
}

struct WordRainView: View {
    let onBack: () -> Void
    @StateObject private var game = RainGame()
    @EnvironmentObject private var rewards: Rewards
    @EnvironmentObject private var progress: LearnProgress
    @State private var field = ""
    @State private var finished = false
    @FocusState private var focused: Bool
    private let timer = Timer.publish(every: 1.0 / 30.0, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            ClayBackdrop(showProps: false)
            VStack(spacing: 0) {
                header
                playfield
            }
            if game.phase == .ready {
                overlay(title: "Word Rain", subtitle: "Words are falling! Type each one to pop it before it lands.", button: "Start")
                    .onAppear { Speaker.shared.say("Word Rain! Type each falling word to pop it before it lands.") }
            }
            if game.paused && game.phase == .playing { pauseCard }
            if game.phase == .over { gameOver }
        }
        .foregroundStyle(.white)
        .onReceive(timer) { _ in game.step(1.0 / 30.0) }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in pauseGame() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didMiniaturizeNotification)) { _ in pauseGame() }
        .onChange(of: field) { _, new in game.input(new); if game.typed.isEmpty { field = "" } }
        .onChange(of: game.phase) { _, phase in
            if phase == .over && !finished {
                finished = true
                rewards.finishedRain(score: game.score)
                rewards.evaluate(progress: progress)
            }
            if phase == .playing { finished = false; field = ""; focused = true }
        }
        .onAppear { focused = true }
    }

    private func pauseGame() {
        guard game.phase == .playing, !game.paused else { return }
        game.paused = true
        field = ""
        Speaker.shared.stop()
    }

    private var pauseCard: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
            VStack(spacing: 14) {
                Image(systemName: "pause.circle.fill").font(.system(size: 54)).foregroundStyle(Clay.sky)
                Text("Paused").font(.display(44)).foregroundStyle(Clay.ink)
                Text("Take a breather. The game is waiting for you.")
                    .font(.system(size: 16, design: .rounded)).foregroundStyle(Clay.ink.opacity(0.7))
                Button { game.paused = false; focused = true } label: {
                    Text("Resume").font(.system(size: 20, weight: .bold, design: .rounded))
                        .padding(.horizontal, 40).padding(.vertical, 14)
                        .background(Clay.ink, in: Capsule()).foregroundStyle(Clay.lime)
                }
                .buttonStyle(ClayPress()).keyboardShortcut(.defaultAction)
            }
            .padding(34)
            .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Clay.cream).shadow(color: .black.opacity(0.25), radius: 20, y: 10))
        }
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
                        .foregroundStyle(i < game.lives ? Clay.coral : .white.opacity(0.6))
                        .scaleEffect(i < game.lives ? 1 : 0.85)
                        .animation(.spring(response: 0.3, dampingFraction: 0.5), value: game.lives)
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 8).background(.white.opacity(0.92), in: Capsule())
            Button { pauseGame() } label: {
                Image(systemName: "pause.fill").font(.system(size: 15, weight: .bold))
                    .frame(width: 40, height: 40).background(Circle().fill(.white.opacity(0.9))).foregroundStyle(Clay.ink)
            }
            .buttonStyle(.plain).keyboardShortcut(.cancelAction).help("Pause (Esc)")
            .opacity(game.phase == .playing ? 1 : 0.4).disabled(game.phase != .playing)
            AudioControls()
        }
        .padding(.horizontal, 28).padding(.top, 20)
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(spacing: 0) {
            Text(label).font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(1.5).opacity(0.7)
            Text(value).font(.display(26)).monospacedDigit()
        }
        .foregroundStyle(.white).softGlow().frame(minWidth: 70)
    }

    private var playfield: some View {
        GeometryReader { geo in
            let bubbleHeight: CGFloat = 54
            ZStack(alignment: .topLeading) {
                // grassy ground strip where words land
                VStack { Spacer(); Rectangle().fill(Clay.lime.opacity(0.0)).frame(height: 1) }
                ForEach(game.drops) { drop in
                    let live = drop.poppedAt == nil
                    bubble(drop)
                        .position(x: max(70, min(geo.size.width - 70, drop.x * geo.size.width)),
                                  y: drop.y * (geo.size.height - bubbleHeight) + bubbleHeight / 2)
                        .scaleEffect(live ? 1 : 1.6).opacity(live ? 1 : 0)
                        .animation(.easeOut(duration: 0.35), value: live)
                }
                if game.combo >= 3 {
                    Text("\(game.combo) in a row!").font(.display(30)).foregroundStyle(Clay.sun).softGlow()
                        .frame(maxWidth: .infinity).padding(.top, 8)
                        .transition(.scale.combined(with: .opacity))
                }
                VStack {
                    Spacer()
                    typedBar.padding(.bottom, 26)
                }
                .frame(maxWidth: .infinity)
                // hidden field that captures the keyboard
                TextField("", text: $field).textFieldStyle(.plain).opacity(0.01).frame(width: 2, height: 2)
                    .focused($focused).disabled(game.phase != .playing)
            }
            .overlay(Color(red: 1, green: 0.3, blue: 0.3).opacity(0.28 * game.splash).allowsHitTesting(false))
            .contentShape(Rectangle())
            .onTapGesture { focused = true }
        }
    }

    private func bubble(_ drop: RainGame.Drop) -> some View {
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
        .scaleEffect(match ? 1.08 : 1)
        .animation(.spring(response: 0.2, dampingFraction: 0.6), value: match)
    }

    private var typedBar: some View {
        Text(game.typed.isEmpty ? "type the falling words" : game.typed)
            .font(.system(size: 28, weight: .bold, design: .monospaced))
            .foregroundStyle(Clay.ink.opacity(game.typed.isEmpty ? 0.45 : 1))
            .padding(.horizontal, 30).padding(.vertical, 12)
            .background(Capsule().fill(.white.opacity(0.95)))
    }

    private func overlay(title: String, subtitle: String, button: String) -> some View {
        ZStack {
            Color.black.opacity(0.28).ignoresSafeArea()
            VStack(spacing: 14) {
                Image(systemName: "cloud.rain.fill").font(.system(size: 54)).foregroundStyle(Clay.sky)
                Text(title).font(.display(46)).foregroundStyle(Clay.ink)
                Text(subtitle).font(.system(size: 17, design: .rounded)).foregroundStyle(Clay.ink.opacity(0.75))
                    .multilineTextAlignment(.center).frame(maxWidth: 360)
                if rewards.rainBest > 0 {
                    Text("Best score: \(rewards.rainBest)").font(.system(size: 14, weight: .bold, design: .monospaced)).foregroundStyle(Clay.ink.opacity(0.6))
                }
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
        let isBest = game.score >= rewards.rainBest && game.score > 0
        return ZStack {
            Color.black.opacity(0.28).ignoresSafeArea()
            VStack(spacing: 12) {
                Text(isBest ? "New best!" : "Good game!").font(.display(46)).foregroundStyle(Clay.ink)
                Text("\(game.score)").font(.display(80)).monospacedDigit().foregroundStyle(Clay.coral)
                Text("points  ·  level \(game.level)").font(.system(size: 16, weight: .bold, design: .monospaced)).foregroundStyle(Clay.ink.opacity(0.6))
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
        }
    }
}
