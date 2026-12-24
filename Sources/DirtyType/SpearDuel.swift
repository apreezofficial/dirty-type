import AppKit
import Combine
import SwiftUI

/// Spear Duel: a typing race. Finish the word on screen to throw your spear forward.
/// The goat throws on its own pace. The first spear to reach the middle wins.
@MainActor
final class DuelGame: ObservableObject {
    enum Phase { case ready, playing, won, lost }

    @Published var phase: Phase = .ready
    @Published var word = ""
    @Published var typed = ""
    @Published var you: CGFloat = 0      // 0...1, your spear's distance to the middle
    @Published var goat: CGFloat = 0     // 0...1, the goat's spear
    @Published var words = 0             // words you finished
    @Published var shake: CGFloat = 0
    var paused = false

    private var goatPace: Double = 0.07  // seconds per goat step, eased with level
    private var goatClock = 0.0
    private var lastWord = ""
    private static let bank = ["sun", "moon", "jump", "candy", "goat", "lamb", "happy", "yellow", "garden", "rocket", "planet",
                               "castle", "dragon", "pirate", "bridge", "summer", "rabbit", "turtle", "monkey", "flower",
                               "pancake", "treasure", "umbrella", "butterfly", "adventure", "keyboard", "spaceship"]

    func start() {
        you = 0; goat = 0; words = 0; typed = ""; goatClock = 0; goatPace = 0.075
        phase = .playing
        nextWord()
        SoundFX.shared.play(.whoosh)
    }

    private func nextWord() {
        var w = Self.bank.randomElement() ?? "sun"
        while w == lastWord { w = Self.bank.randomElement() ?? "sun" }
        lastWord = w; word = w; typed = ""
    }

    func step(_ dt: Double) {
        guard phase == .playing, !paused else { return }
        goatClock += dt
        if goatClock >= goatPace {
            goatClock = 0
            goat += 0.012
            if goat >= 1 { finish(won: false) }
        }
    }

    func input(_ text: String) {
        guard phase == .playing, !paused else { return }
        let lower = text.lowercased()
        guard !lower.isEmpty else { typed = ""; return }
        if lower == word {
            words += 1
            you += 0.085
            SoundFX.shared.play(.ding)
            // the goat gets a little quicker as the duel goes on
            goatPace = max(0.04, 0.075 - Double(words) * 0.0025)
            if you >= 1 { finish(won: true) } else { nextWord() }
        } else if word.hasPrefix(lower) {
            typed = lower
            SoundFX.shared.play(lower.count % 2 == 0 ? .key : .keyAlt)
        } else {
            typed = ""
            shake = 1
            withAnimation(.easeOut(duration: 0.4)) { shake = 0 }
            SoundFX.shared.play(.wrong)
        }
    }

    private func finish(won: Bool) {
        phase = won ? .won : .lost
        SoundFX.shared.play(won ? .win : .gameOver)
    }
}

struct SpearDuelView: View {
    let onBack: () -> Void
    @StateObject private var game = DuelGame()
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
                arena
                wordBar
            }
            if game.phase == .ready { overlay }
            if game.phase == .won || game.phase == .lost { result }
        }
        .foregroundStyle(.white)
        .onReceive(timer) { _ in game.step(1.0 / 30.0) }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in game.paused = true }
        .onChange(of: field) { _, new in game.input(new); if game.typed.isEmpty { field = "" } }
        .onChange(of: game.phase) { _, phase in
            if (phase == .won || phase == .lost) && !finished {
                finished = true
                rewards.recordGame("duel", score: game.words * (phase == .won ? 2 : 1), title: "Spear Duel")
                rewards.evaluate(progress: progress)
            }
            if phase == .playing { finished = false; field = ""; focused = true }
        }
        .onAppear { focused = true }
    }

    private var header: some View {
        HStack(spacing: 14) {
            Button(action: onBack) {
                Text("← Games").font(.system(size: 15, weight: .semibold, design: .rounded))
                    .padding(.horizontal, 18).padding(.vertical, 9)
                    .background(.white.opacity(0.92), in: Capsule()).foregroundStyle(Clay.ink)
            }.buttonStyle(ClayPress())
            Spacer()
            Text("Words \(game.words)").font(.display(26)).monospacedDigit().softGlow()
            Spacer()
            AudioControls()
        }
        .padding(.horizontal, 28).padding(.top, 20)
    }

    /// Woolly on the left, the goat on the right, and two spears meeting in the middle.
    private var arena: some View {
        GeometryReader { geo in
            let W = geo.size.width, H = geo.size.height
            let midY = H / 2 - 30
            let track = W - 480                       // room between the two characters
            let youX = 240 + track * game.you * 0.5 + 60
            let goatX = W - 240 - track * game.goat * 0.5 - 60
            ZStack {
                RoundedRectangle(cornerRadius: 8).fill(Clay.ink.opacity(0.12))
                    .frame(width: track, height: 14).position(x: W / 2, y: midY + 20)
                spear(color: Clay.lime, pointRight: true).position(x: youX, y: midY - 6)
                spear(color: Clay.coral, pointRight: false).position(x: goatX, y: midY + 24)
                WoollyMascot(size: 120).position(x: 150, y: midY)
                goatFigure.position(x: W - 150, y: midY)
            }
            .offset(x: game.shake * 8)
        }
        .frame(height: 320)
    }

    private func spear(color: Color, pointRight: Bool) -> some View {
        HStack(spacing: 0) {
            if !pointRight { Image(systemName: "triangle.fill").font(.system(size: 22)).foregroundStyle(color).rotationEffect(.degrees(-90)) }
            Capsule().fill(color).frame(width: 110, height: 10)
            if pointRight { Image(systemName: "triangle.fill").font(.system(size: 22)).foregroundStyle(color).rotationEffect(.degrees(90)) }
        }
        .shadow(color: color.tinted(-0.5), radius: 0, y: 4)
    }

    private var goatFigure: some View {
        ZStack {
            Ellipse().fill(Color(red: 0.97, green: 0.94, blue: 0.87)).frame(width: 130, height: 90)
            Circle().fill(Color(red: 0.97, green: 0.94, blue: 0.87)).frame(width: 52).offset(x: -46, y: -36)
            Circle().fill(Clay.ink).frame(width: 8).offset(x: -54, y: -40)
        }
        .shadow(color: .black.opacity(0.2), radius: 8, y: 6)
    }

    private var wordBar: some View {
        VStack(spacing: 12) {
            Text(game.word.isEmpty ? " " : game.word)
                .font(.system(size: 46, weight: .heavy, design: .rounded))
                .foregroundStyle(Clay.ink)
                .padding(.horizontal, 36).padding(.vertical, 16)
                .background(Capsule().fill(.white.opacity(0.95)))
                .overlay(alignment: .leading) {
                    Text(String(game.word.prefix(game.typed.count)))
                        .font(.system(size: 46, weight: .heavy, design: .rounded))
                        .foregroundStyle(Clay.coral)
                        .padding(.leading, 36)
                        .opacity(game.typed.isEmpty ? 0 : 1)
                }
            Text("type the word to throw your spear").font(.system(size: 15, weight: .semibold, design: .rounded)).opacity(0.85)
            TextField("", text: $field).textFieldStyle(.plain).opacity(0.01).frame(width: 2, height: 2)
                .focused($focused).disabled(game.phase != .playing)
        }
        .padding(.bottom, 30)
        .contentShape(Rectangle())
        .onTapGesture { focused = true }
    }

    private var overlay: some View {
        ZStack {
            Color.black.opacity(0.28).ignoresSafeArea()
            VStack(spacing: 14) {
                WoollyMascot(size: 100)
                Text("Spear Duel").font(.display(46)).foregroundStyle(Clay.ink)
                Text("Race the goat! Type each word to throw your spear. The first spear to reach the middle wins.")
                    .font(.system(size: 17, design: .rounded)).foregroundStyle(Clay.ink.opacity(0.75))
                    .multilineTextAlignment(.center).frame(maxWidth: 380)
                Button { game.start() } label: {
                    Text("Start the duel").font(.system(size: 20, weight: .bold, design: .rounded))
                        .padding(.horizontal, 40).padding(.vertical, 14)
                        .background(Clay.ink, in: Capsule()).foregroundStyle(Clay.lime)
                }
                .buttonStyle(ClayPress()).keyboardShortcut(.defaultAction)
            }
            .padding(34)
            .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Clay.cream).shadow(color: .black.opacity(0.25), radius: 20, y: 10))
        }
    }

    private var result: some View {
        let won = game.phase == .won
        return ZStack {
            Color.black.opacity(0.28).ignoresSafeArea()
            VStack(spacing: 12) {
                Text(won ? "You won!" : "The goat won").font(.display(46)).foregroundStyle(Clay.ink)
                Text("\(game.words) words").font(.display(60)).monospacedDigit().foregroundStyle(Clay.coral)
                Text(won ? "Your spear reached the middle first!" : "So close. Try again and beat the goat.")
                    .font(.system(size: 16, design: .rounded)).foregroundStyle(Clay.ink.opacity(0.65))
                HStack(spacing: 12) {
                    Button(action: onBack) {
                        Text("Back").font(.system(size: 17, weight: .bold, design: .rounded))
                            .padding(.horizontal, 26).padding(.vertical, 12).background(Clay.ink.opacity(0.1), in: Capsule()).foregroundStyle(Clay.ink)
                    }.buttonStyle(ClayPress())
                    Button { game.start() } label: {
                        Text("Rematch").font(.system(size: 18, weight: .bold, design: .rounded))
                            .padding(.horizontal, 30).padding(.vertical, 13).background(Clay.ink, in: Capsule()).foregroundStyle(Clay.lime)
                    }.buttonStyle(ClayPress()).keyboardShortcut(.defaultAction)
                }
                .padding(.top, 8)
            }
            .padding(34)
            .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Clay.cream).shadow(color: .black.opacity(0.25), radius: 20, y: 10))
            if won { CandyRain(count: 28).allowsHitTesting(false) }
        }
    }
}
