import Combine
import AppKit
import SwiftUI

/// Key Runner: Woolly runs along the meadow. Press the letter above each obstacle to jump over it.
@MainActor
final class RunnerGame: ObservableObject {
    struct Obstacle: Identifiable {
        let id = UUID()
        var x: CGFloat
        let letter: Character
        let kind: Int
        var cleared = false
    }

    enum Phase { case ready, playing, over }

    @Published var obstacles: [Obstacle] = []
    @Published var phase: Phase = .ready
    @Published var paused = false
    @Published var score = 0
    @Published var lives = 3
    @Published var level = 1
    @Published var combo = 0
    @Published var jump: Double = 0      // 0 on the ground, 1 at the top of the jump
    @Published var bonk: CGFloat = 0     // red flash when an obstacle is missed
    @Published var scroll: CGFloat = 0   // ground scroll, for the moving dashes

    let playerX: CGFloat = 0.2
    let zone: CGFloat = 0.84             // letters become active once an obstacle is this close
    private let jumpDuration = 0.7
    private var spawnClock = 0.0
    private var jumped = 0
    private var jumpClock: Double?
    private var pending: [Double] = []
    private var lastLetter: Character = " "

    var speed: CGFloat { min(0.62, 0.27 + 0.028 * CGFloat(level - 1)) }

    /// The obstacle the child should type right now.
    var target: Obstacle? { obstacles.first { !$0.cleared && $0.x <= zone } }

    private var alphabet: [Character] {
        var letters = "asdfjkl"
        if level >= 2 { letters += "gh" }
        if level >= 3 { letters += "qwertyuiop" }
        if level >= 5 { letters += "zxcvbnm" }
        return Array(letters)
    }

    func start() {
        obstacles = []; score = 0; lives = 3; level = 1; combo = 0; jumped = 0
        jump = 0; jumpClock = nil; pending = []; spawnClock = 0.4; lastLetter = " "
        paused = false
        phase = .playing
        SoundFX.shared.play(.whoosh)
    }

    func step(_ dt: Double) {
        guard phase == .playing, !paused else { return }
        scroll += speed * CGFloat(dt)

        spawnClock -= dt
        if spawnClock <= 0 {
            let letters = alphabet.filter { $0 != lastLetter }
            let letter = letters.randomElement() ?? "a"
            lastLetter = letter
            obstacles.append(Obstacle(x: 1.08, letter: letter, kind: Int.random(in: 0..<2)))
            spawnClock = max(1.5, 2.9 - 0.14 * Double(level - 1))
        }
        for index in obstacles.indices { obstacles[index].x -= speed * CGFloat(dt) }

        // queued jumps start so the top of the arc lands on the obstacle
        if !pending.isEmpty {
            pending = pending.map { $0 - dt }
            if pending.contains(where: { $0 <= 0 }) {
                pending.removeAll { $0 <= 0 }
                jumpClock = 0
                SoundFX.shared.play(.jump)
            }
        }
        if let clock = jumpClock {
            let next = clock + dt
            if next >= jumpDuration { jumpClock = nil; jump = 0; SoundFX.shared.play(.land, volume: 0.7) } else { jumpClock = next; jump = sin(.pi * next / jumpDuration) }
        }

        // an obstacle that reaches Woolly without being cleared costs a heart
        let missed = obstacles.filter { !$0.cleared && $0.x <= playerX - 0.02 }
        if !missed.isEmpty {
            obstacles.removeAll { o in missed.contains { $0.id == o.id } }
            lives -= missed.count
            combo = 0
            bonk = 1
            withAnimation(.easeOut(duration: 0.5)) { bonk = 0 }
            SoundFX.shared.play(.ouch)
            if lives <= 0 { phase = .over; SoundFX.shared.play(.gameOver) }
        }
        obstacles.removeAll { $0.x < -0.12 }
    }

    func press(_ raw: Character) {
        guard phase == .playing, !paused, raw.isLetter else { return }
        let key = Character(raw.lowercased())
        guard let index = obstacles.firstIndex(where: { !$0.cleared && $0.x <= zone }) else { return }
        if obstacles[index].letter == key {
            obstacles[index].cleared = true
            let eta = Double(obstacles[index].x - playerX) / Double(speed)
            pending.append(max(0, eta - jumpDuration / 2))
            combo += 1
            jumped += 1
            score += 10 + min(combo, 10) * 2
            SoundFX.shared.play(.pop)
            if combo % 5 == 0 { SoundFX.shared.play(.star) }
            let newLevel = 1 + jumped / 8
            if newLevel > level { level = newLevel; SoundFX.shared.play(.levelUp) }
        } else {
            combo = 0
            SoundFX.shared.play(.wrong)
        }
    }
}

struct KeyRunnerView: View {
    let onBack: () -> Void
    @StateObject private var game = RunnerGame()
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
                track
            }
            if game.phase == .ready { startCard }
            if game.paused && game.phase == .playing { pauseCard }
            if game.phase == .over { overCard }
        }
        .foregroundStyle(.white)
        .onReceive(timer) { _ in game.step(1.0 / 30.0) }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in pauseGame() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didMiniaturizeNotification)) { _ in pauseGame() }
        .onChange(of: field) { _, new in
            for ch in new { game.press(ch) }
            if !new.isEmpty { field = "" }
        }
        .onChange(of: game.phase) { _, phase in
            if phase == .over && !finished {
                finished = true
                rewards.finishedRunner(score: game.score)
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

    // MARK: Track

    private var track: some View {
        GeometryReader { geo in
            let groundHeight: CGFloat = 120
            let groundTop = geo.size.height - groundHeight
            ZStack(alignment: .topLeading) {
                ground(width: geo.size.width, height: groundHeight).position(x: geo.size.width / 2, y: groundTop + groundHeight / 2)

                // shadow under Woolly shrinks as he jumps
                Ellipse().fill(.black.opacity(0.22 - 0.1 * game.jump))
                    .frame(width: 70 - 22 * game.jump, height: 14)
                    .position(x: game.playerX * geo.size.width, y: groundTop + 6)

                ForEach(game.obstacles) { obstacle in
                    let x = obstacle.x * geo.size.width
                    let isTarget = game.target?.id == obstacle.id
                    obstacleArt(obstacle.kind)
                        .position(x: x, y: groundTop - 18)
                        .opacity(obstacle.cleared ? 0.55 : 1)
                    if !obstacle.cleared {
                        letterBubble(obstacle.letter, active: obstacle.x <= game.zone, target: isTarget)
                            .position(x: x, y: groundTop - 100)
                    }
                }

                WoollyMascot(size: 78)
                    .rotationEffect(.degrees(game.jump * -10))
                    .position(x: game.playerX * geo.size.width, y: groundTop - 40 - game.jump * 130)

                if game.combo >= 3 {
                    Text("\(game.combo) in a row!").font(.display(30)).foregroundStyle(Clay.sun).softGlow()
                        .frame(maxWidth: .infinity).padding(.top, 14)
                }
                TextField("", text: $field).textFieldStyle(.plain).opacity(0.01).frame(width: 2, height: 2)
                    .focused($focused).disabled(game.phase != .playing)
            }
            .overlay(Color(red: 1, green: 0.3, blue: 0.3).opacity(0.28 * game.bonk).allowsHitTesting(false))
            .contentShape(Rectangle())
            .onTapGesture { focused = true }
        }
    }

    private func ground(width: CGFloat, height: CGFloat) -> some View {
        ZStack(alignment: .top) {
            Rectangle().fill(LinearGradient(colors: [Clay.lime.tinted(-0.35), Clay.lime.tinted(-0.62)], startPoint: .top, endPoint: .bottom))
            Rectangle().fill(Clay.lime.tinted(0.1)).frame(height: 6)
            let gap: CGFloat = 0.14
            let offset = game.scroll.truncatingRemainder(dividingBy: gap)
            ForEach(0..<9, id: \.self) { i in
                Capsule().fill(.white.opacity(0.25)).frame(width: 46, height: 6)
                    .position(x: (CGFloat(i) * gap - offset) * width, y: height * 0.6)
            }
        }
        .frame(width: width, height: height)
        .clipped()
    }

    @ViewBuilder private func obstacleArt(_ kind: Int) -> some View {
        if kind == 0 {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color(red: 0.62, green: 0.66, blue: 0.70))
                    .frame(width: 66, height: 46)
                RoundedRectangle(cornerRadius: 10, style: .continuous).fill(.white.opacity(0.3))
                    .frame(width: 24, height: 10).offset(x: -12, y: -12)
            }
        } else {
            ZStack {
                ForEach(Array([(-18.0, 6.0, 30.0), (0.0, -6.0, 38.0), (18.0, 6.0, 30.0)].enumerated()), id: \.offset) { _, c in
                    Circle().fill(Color(red: 0.26, green: 0.58, blue: 0.32)).frame(width: c.2, height: c.2).offset(x: c.0, y: c.1)
                }
                Circle().fill(Clay.coral).frame(width: 9, height: 9).offset(x: -10, y: -2)
                Circle().fill(Clay.sun).frame(width: 9, height: 9).offset(x: 12, y: 8)
            }
            .frame(width: 70, height: 50)
        }
    }

    private func letterBubble(_ letter: Character, active: Bool, target: Bool) -> some View {
        Text(String(letter).uppercased())
            .font(.system(size: target ? 36 : 28, weight: .heavy, design: .rounded))
            .foregroundStyle(Clay.ink.opacity(active ? 1 : 0.4))
            .frame(width: target ? 66 : 52, height: target ? 66 : 52)
            .background(Circle().fill(target ? Clay.lime : .white.opacity(active ? 0.95 : 0.6))
                .shadow(color: target ? Clay.lime.opacity(0.9) : .clear, radius: 12))
            .overlay(Circle().stroke(.white, lineWidth: target ? 4 : 2))
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: target)
    }

    // MARK: Cards

    private var startCard: some View {
        card {
            WoollyMascot(size: 96)
            Text("Key Runner").font(.display(46)).foregroundStyle(Clay.ink)
            Text("Woolly is running! Press the letter above each obstacle to jump over it.")
                .font(.system(size: 17, design: .rounded)).foregroundStyle(Clay.ink.opacity(0.75))
                .multilineTextAlignment(.center).frame(maxWidth: 360)
            if rewards.runnerBest > 0 {
                Text("Best score: \(rewards.runnerBest)").font(.system(size: 14, weight: .bold, design: .monospaced)).foregroundStyle(Clay.ink.opacity(0.6))
            }
            primary("Run!") { game.start() }
        }
        .onAppear { Speaker.shared.say("Key Runner! Press the letter above each obstacle to help Woolly jump.") }
    }

    private var overCard: some View {
        let isBest = game.score >= rewards.runnerBest && game.score > 0
        return card {
            Text(isBest ? "New best!" : "Good run!").font(.display(46)).foregroundStyle(Clay.ink)
            Text("\(game.score)").font(.display(80)).monospacedDigit().foregroundStyle(Clay.coral)
            Text("points  ·  level \(game.level)").font(.system(size: 16, weight: .bold, design: .monospaced)).foregroundStyle(Clay.ink.opacity(0.6))
            HStack(spacing: 12) {
                Button(action: onBack) {
                    Text("Back").font(.system(size: 17, weight: .bold, design: .rounded))
                        .padding(.horizontal, 26).padding(.vertical, 12).background(Clay.ink.opacity(0.1), in: Capsule()).foregroundStyle(Clay.ink)
                }.buttonStyle(ClayPress())
                primary("Run again") { game.start() }
            }
            .padding(.top, 8)
        }
    }

    private func primary(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.system(size: 20, weight: .bold, design: .rounded))
                .padding(.horizontal, 36).padding(.vertical, 14)
                .background(Clay.ink, in: Capsule()).foregroundStyle(Clay.lime)
        }
        .buttonStyle(ClayPress()).keyboardShortcut(.defaultAction)
    }

    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        ZStack {
            Color.black.opacity(0.28).ignoresSafeArea()
            VStack(spacing: 12) { content() }
                .padding(34)
                .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Clay.cream).shadow(color: .black.opacity(0.25), radius: 20, y: 10))
        }
    }
}
