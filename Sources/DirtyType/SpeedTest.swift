import SwiftUI

// MARK: - Layout that wraps words like a paragraph

struct FlowLayout: Layout {
    var lineSpacing: CGFloat = 14

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, widest: CGFloat = 0
        for sub in subviews {
            let size = sub.sizeThatFits(.unspecified)
            if x + size.width > maxWidth && x > 0 { y += rowHeight + lineSpacing; x = 0; rowHeight = 0 }
            x += size.width
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x)
        }
        return CGSize(width: widest, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for sub in subviews {
            let size = sub.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX && x > bounds.minX { y += rowHeight + lineSpacing; x = bounds.minX; rowHeight = 0 }
            sub.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width
            rowHeight = max(rowHeight, size.height)
        }
    }
}

// MARK: - Passages

enum SpeedPrompts {
    static let modes = ["Sentences", "Home row", "Reach", "Words"]

    private static let sentences = [
        "small steps make a steady rhythm so give each word a little room and let your hands find their way",
        "the quick brown fox jumps over the lazy dog while the sun slowly sets behind the hills",
        "every great typist started with one finger so keep going and soon your hands will fly",
        "a friendly lamb ran across the green meadow and hopped over every rock and bush",
        "rain fell on the roof and the cat curled up by the window to listen to the drops",
        "pack my box with five dozen jugs of milk and carry them all the way to the market",
    ]
    private static let homeRow = [
        "asdf jkl; asdf jkl; sad lad fall ask flask salad dad had all gas sass lass",
        "fall slash flask glad hall shall ask dad a sad lad had a salad",
    ]
    private static let reach = [
        "quiet rivers flow past open windows while bright ideas take shape and travel far",
        "photographers wrote powerful reports about people who explored purple mountains",
    ]
    private static let wordBank = ["cat", "dog", "sun", "moon", "star", "tree", "frog", "jump", "play", "fish", "bird", "cake", "rain", "wind",
                                   "snow", "goat", "ship", "king", "lamp", "ball", "rocket", "planet", "garden", "pencil", "rabbit", "turtle",
                                   "castle", "dragon", "flower", "jungle", "bridge", "pirate", "wizard", "summer", "yellow", "orange", "happy"]

    static func make(_ mode: String, avoiding last: String = "") -> String {
        var pick: String
        repeat {
            switch mode {
            case "Home row": pick = homeRow.randomElement() ?? homeRow[0]
            case "Reach": pick = reach.randomElement() ?? reach[0]
            case "Words": pick = (0..<18).compactMap { _ in wordBank.randomElement() }.joined(separator: " ")
            default: pick = sentences.randomElement() ?? sentences[0]
            }
        } while pick == last && mode != "Words"
        return pick
    }
}

struct SpeedResult {
    let wpm: Int
    let accuracy: Int
    let seconds: Int
    let ghostWon: Bool
    let ghostOn: Bool
    let newBest: Bool
    let hitGoal: Bool
}

// MARK: - Speed test

struct SpeedTestView: View {
    let name: String
    let goalWPM: Int
    let onBack: () -> Void

    @EnvironmentObject private var rewards: Rewards
    @EnvironmentObject private var progress: LearnProgress
    @AppStorage("speedKeyboard") private var showKeyboard = true
    @AppStorage("speedGhost") private var ghostOn = true
    @AppStorage("speedBlur") private var blurOn = false
    @AppStorage("speedMode") private var mode = "Sentences"
    @AppStorage("speedCandy") private var candyKeys = false
    @StateObject private var tracker = KeyTracker()

    @State private var prompt = ""
    @State private var input = ""
    @State private var started: Date?
    @State private var attempts = 0
    @State private var errors = 0
    @State private var result: SpeedResult?
    @FocusState private var focused: Bool

    private var target: [Character] { Array(prompt) }
    private var typed: [Character] { Array(input) }
    private var hasMistake: Bool { zip(typed, target).contains { $0 != $1 } }
    private var next: Character? { !hasMistake && typed.count < target.count ? target[typed.count] : nil }
    /// The ghost types at your best speed, or at your goal until you set a best.
    private var ghostWPM: Int { max(10, rewards.speedBest > 0 ? rewards.speedBest : (goalWPM > 0 ? goalWPM : 30)) }
    private var ghostSeconds: Double { Double(max(prompt.count, 1)) / (Double(ghostWPM) * 5 / 60) }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                ClayBackdrop(showProps: false)
                VStack {
                    header
                    Spacer()
                }
                sheet.frame(height: max(540, geo.size.height - 104))
            }
        }
        .onAppear {
            if prompt.isEmpty { newPassage() }
            focused = true
            tracker.expectedCharacter = next
            tracker.start()
        }
        .onDisappear { tracker.stop() }
        .onChange(of: input) { _, _ in tracker.expectedCharacter = next }
        .onChange(of: prompt) { _, _ in tracker.expectedCharacter = next }
    }

    // MARK: Header and sheet

    private var header: some View {
        HStack {
            Button(action: onBack) {
                Text("← Home").font(.system(size: 15, weight: .semibold, design: .rounded))
                    .padding(.horizontal, 18).padding(.vertical, 9)
                    .background(.white.opacity(0.92), in: Capsule()).foregroundStyle(Clay.ink)
            }.buttonStyle(ClayPress())
            Spacer()
            Text("Speed test").font(.display(34)).foregroundStyle(.white).softGlow()
            Spacer()
            AudioControls()
        }
        .padding(.horizontal, 28).padding(.top, 20)
    }

    private var sheet: some View {
        UnevenRoundedRectangle(topLeadingRadius: 46, topTrailingRadius: 46)
            .fill(Clay.cream)
            .shadow(color: .black.opacity(0.18), radius: 24, x: 0, y: -6)
            .overlay {
                ZStack {
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 18) {
                            controls
                            statsRow
                            raceBar
                            passage
                            if showKeyboard {
                                PhysicalKeyboard(next: next, tracker: tracker, candy: candyKeys).frame(maxWidth: 760).frame(maxWidth: .infinity)
                                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                            }
                            TextField("", text: $input).textFieldStyle(.plain).opacity(0.01).frame(width: 2, height: 2)
                                .focused($focused).disabled(result != nil)
                                .onChange(of: input) { old, new in record(old: old, new: new) }
                        }
                        .padding(.horizontal, 40).padding(.top, 22).padding(.bottom, 26)
                    }
                    if let result { resultCard(result) }
                }
            }
            .padding(.horizontal, 28)
            .foregroundStyle(Clay.ink)
            .contentShape(Rectangle())
            .onTapGesture { focused = true }
    }

    // MARK: Controls

    private var controls: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                ForEach(SpeedPrompts.modes, id: \.self) { m in
                    chip(m, on: mode == m) { mode = m; newPassage() }
                }
                Spacer()
                chipButton("New passage", icon: "arrow.triangle.2.circlepath") { newPassage() }
                chipButton("Restart", icon: "arrow.counterclockwise") { restart() }.keyboardShortcut("r", modifiers: .command)
            }
            HStack(spacing: 8) {
                Text("TOOLS").font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(1.6).opacity(0.55)
                chip("Keyboard", icon: "keyboard", on: showKeyboard) { withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { showKeyboard.toggle() } }
                chip("Ghost", icon: "hare.fill", on: ghostOn) { ghostOn.toggle() }
                chip("Blur ahead", icon: "eye.slash.fill", on: blurOn) { blurOn.toggle() }
                if showKeyboard {
                    chip("Candy keys", icon: "paintpalette.fill", on: candyKeys) { candyKeys.toggle() }
                }
                Spacer()
                if ghostOn {
                    Text("Ghost runs at \(ghostWPM) WPM\(rewards.speedBest > 0 ? " (your best)" : " (your goal)")")
                        .font(.system(size: 12, weight: .semibold, design: .rounded)).opacity(0.6)
                }
            }
        }
    }

    private func chip(_ title: String, icon: String? = nil, on: Bool, action: @escaping () -> Void) -> some View {
        Button { action(); focused = true } label: {
            HStack(spacing: 6) {
                if let icon { Image(systemName: icon).font(.system(size: 12, weight: .bold)) }
                Text(title)
            }
            .font(.system(size: 14, weight: .bold, design: .rounded))
            .padding(.horizontal, 14).padding(.vertical, 9)
            .background(Capsule().fill(on ? Clay.ink : Clay.ink.opacity(0.09)))
            .foregroundStyle(on ? Clay.lime : Clay.ink)
        }
        .buttonStyle(ClayPress())
    }

    private func chipButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button { action(); focused = true } label: {
            Label(title, systemImage: icon)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .padding(.horizontal, 14).padding(.vertical, 9)
                .background(Capsule().fill(Clay.sky.opacity(0.8)))
        }
        .buttonStyle(ClayPress())
    }

    // MARK: Live numbers

    private func liveStats(_ now: Date) -> (wpm: Int, accuracy: Int, seconds: Int) {
        guard let started else { return (0, 100, 0) }
        let elapsed = max(now.timeIntervalSince(started), 0.1)
        let correct = zip(typed, target).filter { $0 == $1 }.count
        let wpm = elapsed > 1.5 ? Int((Double(correct) / 5) / (elapsed / 60)) : 0
        let accuracy = attempts == 0 ? 100 : Int(Double(attempts - errors) / Double(attempts) * 100)
        return (wpm, accuracy, Int(elapsed))
    }

    private var statsRow: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { timeline in
            let stats = liveStats(timeline.date)
            HStack(spacing: 14) {
                statCard("WPM", "\(stats.wpm)", Clay.lime)
                statCard("ACCURACY", "\(stats.accuracy)%", Clay.sky)
                statCard("TIME", "\(stats.seconds)s", Clay.sun)
                statCard("BEST", rewards.speedBest > 0 ? "\(rewards.speedBest)" : "–", Clay.coral)
            }
        }
    }

    private func statCard(_ label: String, _ value: String, _ color: Color) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.display(28)).monospacedDigit()
            Text(label).font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(1.4).opacity(0.65)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 8)
        .clay(color, radius: 20)
    }

    // MARK: Race bar

    private var raceBar: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { timeline in
            let youProgress = prompt.isEmpty ? 0 : Double(min(typed.count, prompt.count)) / Double(prompt.count)
            let ghostProgress: Double = {
                guard ghostOn, let started else { return 0 }
                return min(1, timeline.date.timeIntervalSince(started) / ghostSeconds)
            }()
            GeometryReader { geo in
                let travel = max(1, geo.size.width - 40)
                ZStack(alignment: .leading) {
                    Capsule().fill(Clay.ink.opacity(0.1)).frame(height: 10).offset(y: 14)
                    Capsule().fill(Clay.lime).frame(width: max(10, travel * youProgress + 20), height: 10).offset(y: 14)
                        .animation(.easeOut(duration: 0.15), value: youProgress)
                    if ghostOn {
                        WoollyMascot(size: 36).saturation(0).opacity(0.45)
                            .offset(x: travel * ghostProgress, y: 0)
                            .help("The ghost")
                    }
                    WoollyMascot(size: 36).offset(x: travel * youProgress, y: -2)
                        .animation(.easeOut(duration: 0.15), value: youProgress)
                    Image(systemName: "flag.checkered").font(.system(size: 16, weight: .bold))
                        .frame(maxWidth: .infinity, alignment: .trailing).offset(y: -14).opacity(0.6)
                }
            }
            .frame(height: 44)
        }
    }

    // MARK: Passage

    private struct WordSpec: Identifiable {
        let id: Int
        let start: Int
        let chars: [Character]
    }

    private var words: [WordSpec] {
        var out: [WordSpec] = []
        var index = 0
        let parts = prompt.split(separator: " ", omittingEmptySubsequences: false)
        for (i, part) in parts.enumerated() {
            var chars = Array(part)
            if i < parts.count - 1 { chars.append(" ") }
            out.append(WordSpec(id: i, start: index, chars: chars))
            index += chars.count
        }
        return out
    }

    private var passage: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { timeline in
            let ghostIndex: Int? = {
                guard ghostOn, let started, result == nil else { return nil }
                return min(prompt.count - 1, Int(timeline.date.timeIntervalSince(started) * Double(ghostWPM) * 5 / 60))
            }()
            FlowLayout(lineSpacing: 16) {
                ForEach(words) { word in
                    HStack(spacing: 0) {
                        ForEach(Array(word.chars.enumerated()), id: \.offset) { offset, ch in
                            charView(index: word.start + offset, ch: ch, ghost: ghostIndex)
                        }
                    }
                    .blur(radius: blurOn && word.start > typed.count + 14 ? 7 : 0)
                    .animation(.easeOut(duration: 0.25), value: typed.count)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(.white.opacity(0.75)))
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(.white, lineWidth: 2))
        }
    }

    private func charView(index: Int, ch: Character, ghost: Int?) -> some View {
        let isCaret = index == typed.count
        let wrong = index < typed.count && typed[index] != ch
        let right = index < typed.count && typed[index] == ch
        let color: Color = wrong ? Color(red: 0.88, green: 0.22, blue: 0.24) : (right ? Clay.ink : Clay.ink.opacity(0.38))
        return Text(ch == " " ? "\u{00A0}" : String(ch))
            .font(.system(size: 32, weight: .semibold, design: .monospaced))
            .foregroundStyle(color)
            .underline(wrong && ch != " ", color: Color(red: 0.88, green: 0.22, blue: 0.24))
            .background {
                if isCaret { RoundedRectangle(cornerRadius: 5).fill(Clay.lime.opacity(0.85)) }
                else if wrong && ch == " " { RoundedRectangle(cornerRadius: 5).fill(Color(red: 0.88, green: 0.22, blue: 0.24).opacity(0.3)) }
            }
            .overlay(alignment: .bottom) {
                if let ghost, ghost == index {
                    RoundedRectangle(cornerRadius: 2).fill(Clay.sky).frame(height: 5).offset(y: 4)
                }
            }
    }

    // MARK: Result

    private func resultCard(_ r: SpeedResult) -> some View {
        ZStack {
            Color.black.opacity(0.3).clipShape(UnevenRoundedRectangle(topLeadingRadius: 46, topTrailingRadius: 46))
            VStack(spacing: 12) {
                Text(r.ghostOn && r.ghostWon ? "You beat the ghost!" : (r.newBest ? "New personal best!" : "Nice run, \(name)!"))
                    .font(.display(40)).multilineTextAlignment(.center)
                HStack(spacing: 34) {
                    resultStat("\(r.wpm)", "WPM")
                    resultStat("\(r.accuracy)%", "ACCURACY")
                    resultStat("\(r.seconds)s", "TIME")
                }
                .padding(.vertical, 6)
                if r.ghostOn && !r.ghostWon {
                    Text("The ghost was a little faster. Try again!").font(.system(size: 16, design: .rounded)).opacity(0.7)
                }
                if r.hitGoal { Label("You hit your \(goalWPM) WPM goal!", systemImage: "target").font(.system(size: 16, weight: .bold, design: .rounded)) }
                HStack(spacing: 12) {
                    Button { restart() } label: {
                        Text("Same passage").font(.system(size: 17, weight: .bold, design: .rounded))
                            .padding(.horizontal, 24).padding(.vertical, 12).background(Clay.ink.opacity(0.1), in: Capsule())
                    }.buttonStyle(ClayPress())
                    Button { newPassage() } label: {
                        Text("New passage").font(.system(size: 18, weight: .bold, design: .rounded))
                            .padding(.horizontal, 30).padding(.vertical, 13)
                            .background(Clay.ink, in: Capsule()).foregroundStyle(Clay.lime)
                    }
                    .buttonStyle(ClayPress()).keyboardShortcut(.defaultAction)
                }
                .padding(.top, 6)
            }
            .padding(34)
            .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Clay.cream).shadow(color: .black.opacity(0.25), radius: 20, y: 10))
            if r.ghostWon || r.newBest { CandyRain(count: 30).clipShape(UnevenRoundedRectangle(topLeadingRadius: 46, topTrailingRadius: 46)) }
        }
        .transition(.opacity)
    }

    private func resultStat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.display(46)).monospacedDigit()
            Text(label).font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(1.4).opacity(0.6)
        }
    }

    // MARK: Logic

    private func newPassage() {
        prompt = SpeedPrompts.make(mode, avoiding: prompt)
        restart()
    }

    private func restart() {
        withAnimation(.easeOut(duration: 0.2)) { result = nil }
        input = ""; started = nil; attempts = 0; errors = 0
        focused = true
    }

    /// Typing here is silent on purpose: no sound for each key.
    private func record(old: String, new: String) {
        guard result == nil else { return }
        if new.count > prompt.count { input = String(new.prefix(prompt.count)); return }
        if started == nil && !new.isEmpty { started = Date() }
        let before = Array(old), after = Array(new)
        let common = zip(before, after).prefix(while: { $0 == $1 }).count
        if after.count > common {
            for index in common..<after.count {
                attempts += 1
                if index >= target.count || after[index] != target[index] { errors += 1 }
            }
        }
        guard new == prompt, let started else { return }
        let elapsed = max(Date().timeIntervalSince(started), 0.1)
        let wpm = Int((Double(prompt.count) / 5) / (elapsed / 60))
        let accuracy = attempts == 0 ? 100 : Int(Double(attempts - errors) / Double(attempts) * 100)
        let ghostWon = ghostOn && elapsed < ghostSeconds
        let newBest = wpm > rewards.speedBest
        let hitGoal = goalWPM > 0 && wpm >= goalWPM
        let finished = SpeedResult(wpm: wpm, accuracy: accuracy, seconds: Int(elapsed.rounded(.up)),
                                   ghostWon: ghostWon, ghostOn: ghostOn, newBest: newBest, hitGoal: hitGoal)
        rewards.finishedSpeed(wpm: wpm, beatGhost: ghostWon, hitGoal: hitGoal)
        rewards.evaluate(progress: progress)
        SoundFX.shared.play(ghostWon || newBest ? .win : .ding)
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { result = finished }
    }
}
