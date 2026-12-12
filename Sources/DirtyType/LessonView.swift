import SwiftUI

// MARK: - Mascot

/// Woolly, a clay lamb who cheers you on. Blinks, bobs and can talk.
struct WoollyMascot: View {
    var size: CGFloat = 120
    var talking = false

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let blink = t.truncatingRemainder(dividingBy: 4.2) > 4.05
            let bob = sin(t * 1.6) * size * 0.015
            let mouth = talking ? abs(sin(t * 9)) : 0
            let wool = Color(red: 0.99, green: 0.97, blue: 0.93)
            let woolShade = Color(red: 0.88, green: 0.84, blue: 0.78)
            let blobs: [(CGFloat, CGFloat, CGFloat)] = [(-0.30, -0.22, 0.30), (0, -0.33, 0.34), (0.30, -0.22, 0.30), (-0.40, 0.04, 0.26), (0.40, 0.04, 0.26)]
            ZStack {
                ForEach(0..<2, id: \.self) { side in
                    Ellipse().fill(Color(red: 1, green: 0.78, blue: 0.74))
                        .frame(width: size * 0.28, height: size * 0.16)
                        .rotationEffect(.degrees(side == 0 ? -20 : 20))
                        .offset(x: size * (side == 0 ? -0.46 : 0.46), y: size * 0.06)
                }
                ForEach(Array(blobs.enumerated()), id: \.offset) { _, b in
                    Circle().fill(woolShade).frame(width: size * b.2, height: size * b.2)
                        .offset(x: size * b.0, y: size * b.1 + size * 0.02)
                }
                ForEach(Array(blobs.enumerated()), id: \.offset) { _, b in
                    Circle().fill(RadialGradient(colors: [.white, wool], center: .init(x: 0.35, y: 0.3), startRadius: 1, endRadius: size * 0.2))
                        .frame(width: size * b.2, height: size * b.2)
                        .offset(x: size * b.0, y: size * b.1)
                }
                Ellipse()
                    .fill(LinearGradient(colors: [Color(red: 1, green: 0.92, blue: 0.84), Color(red: 1, green: 0.84, blue: 0.74)], startPoint: .top, endPoint: .bottom))
                    .frame(width: size * 0.62, height: size * 0.58).offset(y: size * 0.1)
                ForEach(0..<2, id: \.self) { side in
                    Capsule().fill(Clay.ink)
                        .frame(width: size * 0.075, height: blink ? size * 0.012 : size * 0.1)
                        .offset(x: size * (side == 0 ? -0.15 : 0.15), y: size * 0.07)
                    Circle().fill(Color(red: 1, green: 0.6, blue: 0.62).opacity(0.55)).frame(width: size * 0.11)
                        .offset(x: size * (side == 0 ? -0.23 : 0.23), y: size * 0.17)
                }
                Ellipse().fill(Color(red: 0.96, green: 0.52, blue: 0.58)).frame(width: size * 0.09, height: size * 0.06).offset(y: size * 0.15)
                if mouth > 0.25 {
                    Ellipse().fill(Color(red: 0.55, green: 0.12, blue: 0.2)).frame(width: size * 0.09, height: size * 0.04 + size * 0.06 * mouth).offset(y: size * 0.23)
                } else {
                    Capsule().fill(Clay.ink.opacity(0.7)).frame(width: size * 0.09, height: size * 0.014).offset(y: size * 0.22)
                }
            }
            .frame(width: size, height: size)
            .offset(y: bob)
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Lesson player

struct LessonView: View {
    let lesson: Lesson
    let onClose: () -> Void
    let onOpen: (Lesson) -> Void
    @EnvironmentObject private var progress: LearnProgress
    @EnvironmentObject private var rewards: Rewards
    @AppStorage("textScale") private var textScale = 1.25
    @State private var stage = 0
    @State private var results: [(accuracy: Int, wpm: Int)] = []
    @State private var drillID = 0

    private var totalStages: Int { lesson.slides.count + lesson.drills.count }
    private var isFinished: Bool { stage >= totalStages }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                ClayBackdrop(showProps: false)
                VStack {
                    header
                    Spacer()
                }
                sheet.frame(height: max(520, geo.size.height - 104))
            }
        }
    }

    private var header: some View {
        HStack {
            Button(action: onClose) {
                Text("← Learn").font(.system(size: 15, weight: .semibold, design: .rounded))
                    .padding(.horizontal, 18).padding(.vertical, 9)
                    .background(.white.opacity(0.92), in: Capsule()).foregroundStyle(Clay.ink)
            }.buttonStyle(ClayPress())
            Spacer()
            Text(lesson.title).font(.display(26)).foregroundStyle(.white).softGlow()
            Spacer()
            Button { textScale = TextScale.next(textScale); SoundFX.shared.play(.boop) } label: {
                Text("Aa").font(.system(size: 16, weight: .heavy, design: .rounded))
                    .frame(height: 40).padding(.horizontal, 12)
                    .background(Capsule().fill(.white.opacity(0.9))).foregroundStyle(Clay.ink)
            }
            .buttonStyle(.plain).help("Text size: \(TextScale.name(textScale)). Click to change.")
            AudioControls()
            Text(isFinished ? "Done" : "\(stage + 1) / \(totalStages)")
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(.white.opacity(0.92), in: Capsule()).foregroundStyle(Clay.ink)
        }
        .padding(.horizontal, 36).padding(.top, 22)
    }

    private var sheet: some View {
        UnevenRoundedRectangle(topLeadingRadius: 46, topTrailingRadius: 46)
            .fill(Color(red: 0.995, green: 0.97, blue: 0.88))
            .shadow(color: .black.opacity(0.18), radius: 24, x: 0, y: -6)
            .overlay {
                HStack(alignment: .top, spacing: 36) {
                    illustration.frame(width: 270)
                    content.frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .padding(.horizontal, 44).padding(.vertical, 32)
            }
            .padding(.horizontal, 28)
    }

    // Left: ring + mascot + title, like a "now playing" card.
    private var illustration: some View {
        let fraction = totalStages == 0 ? 1 : Double(min(stage, totalStages)) / Double(totalStages)
        let letters = lesson.focus.split(separator: " ").prefix(3).map(String.init)
        return VStack(spacing: 18) {
            ZStack {
                Circle().fill(Color(red: 1, green: 0.93, blue: 0.70).opacity(0.7))
                Circle().stroke(Clay.ink.opacity(0.10), lineWidth: 12)
                Circle().trim(from: 0, to: max(0.02, fraction))
                    .stroke(Clay.coral, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.6, dampingFraction: 0.8), value: fraction)
                WoollyMascot(size: 170, talking: !isFinished && stage < lesson.slides.count)
                ForEach(Array(letters.enumerated()), id: \.offset) { index, letter in
                    ClayKey(letter: letter.count > 2 ? String(letter.prefix(1)) : letter,
                            color: [Clay.coral, Clay.sky, Clay.lime][index % 3], size: 52)
                        .rotationEffect(.degrees([-10, 8, -6][index % 3]))
                        .offset(x: [-96, 98, 70][index % 3], y: [-58, -30, 82][index % 3])
                }
            }
            .frame(width: 250, height: 250)
            VStack(spacing: 6) {
                Text(lesson.title).font(.display(26)).multilineTextAlignment(.center)
                Text(lesson.blurb).font(.system(size: 15, design: .rounded)).opacity(0.7).multilineTextAlignment(.center)
            }
            .foregroundStyle(Clay.ink)
        }
    }

    @ViewBuilder private var content: some View {
        if isFinished {
            ResultView(lesson: lesson, results: results, onNext: { if let next = Curriculum.next(after: lesson.id) { onOpen(next) } }, onClose: onClose)
                .onAppear { progress.record(lesson.id, stars: stars); rewards.practiced(); rewards.evaluate(progress: progress) }
        } else if stage < lesson.slides.count {
            SlideView(slide: lesson.slides[stage], canGoBack: stage > 0,
                      onBack: { SoundFX.shared.play(.back); withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) { stage -= 1 } },
                      onNext: { SoundFX.shared.play(.swish); withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) { stage += 1 } })
                .id(stage)
                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
        } else {
            DrillView(prompt: lesson.drills[stage - lesson.slides.count]) { accuracy, wpm in
                results.append((accuracy, wpm))
                withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) { stage += 1 }
            }
            .id("drill-\(stage)-\(drillID)")
            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
        }
    }

    private var stars: Int {
        guard !results.isEmpty else { return 3 }
        let accuracy = results.map(\.accuracy).reduce(0, +) / results.count
        return accuracy >= 97 ? 3 : (accuracy >= 90 ? 2 : 1)
    }
}

// MARK: - Slide

struct SlideView: View {
    let slide: Slide
    let canGoBack: Bool
    let onBack: () -> Void
    let onNext: () -> Void
    @AppStorage("textScale") private var scale = 1.25

    private var spoken: String {
        slide.title + ". " + slide.body + (slide.tips.isEmpty ? "" : ". " + slide.tips.map(\.text).joined(separator: ". "))
    }

    var body: some View {
        let fingers = slide.keys.reduce(into: Set<Finger>()) { $0.formUnion(Keymap.fingers(for: $1)) }
        let titleScale = 1 + (scale - 1) * 0.6
        let buttonScale = 1 + (scale - 1) * 0.5
        VStack(alignment: .leading, spacing: 12) {
          ScrollView(showsIndicators: false) {
           VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .firstTextBaseline) {
                Text(slide.title).font(.display(40 * titleScale)).tracking(-1)
                Spacer()
                ReadAloudButton(text: spoken)
            }
            Text(slide.body).font(.system(size: 19 * scale, design: .rounded)).lineSpacing(4).fixedSize(horizontal: false, vertical: true)
            if !slide.tips.isEmpty {
                HStack(spacing: 16) {
                    ForEach(Array(slide.tips.enumerated()), id: \.offset) { index, tip in
                        VStack(spacing: 10) {
                            Image(systemName: tip.icon).font(.system(size: 34, weight: .bold))
                            Text(tip.text).font(.system(size: 16 * scale, weight: .bold, design: .rounded)).multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 26)
                        .clay([Clay.sky, Clay.lime, Clay.coral][index % 3], radius: 26)
                    }
                }
                .padding(.top, 14)
            }
            if !slide.keys.isEmpty {
                KeyboardDiagram(highlight: slide.keys).padding(.top, 6)
            }
            if slide.showHands {
                HandsView(active: fingers).frame(maxWidth: .infinity)
            }
           }
          }
            HStack {
                if canGoBack {
                    Button(action: onBack) {
                        Text("Back").font(.system(size: 16 * buttonScale, weight: .bold, design: .rounded))
                            .padding(.horizontal, 22).padding(.vertical, 12)
                            .background(Clay.ink.opacity(0.1), in: Capsule())
                    }.buttonStyle(ClayPress())
                }
                Spacer()
                Button(action: onNext) {
                    Text("Next  →").font(.system(size: 17 * buttonScale, weight: .bold, design: .rounded))
                        .padding(.horizontal, 30).padding(.vertical, 13)
                        .background(Clay.ink, in: Capsule()).foregroundStyle(Clay.lime)
                }
                .buttonStyle(ClayPress())
                .keyboardShortcut(.defaultAction)
            }
        }
        .foregroundStyle(Clay.ink)
        .onAppear { Speaker.shared.say(spoken) }
        .onDisappear { Speaker.shared.stop() }
    }
}

// MARK: - Drill

struct DrillView: View {
    let prompt: String
    let onFinish: (Int, Int) -> Void
    @State private var input = ""
    @State private var started: Date?
    @State private var attempts = 0
    @State private var errors = 0
    @State private var done = false
    @AppStorage("textScale") private var scale = 1.25
    @FocusState private var focused: Bool

    private var target: [Character] { Array(prompt) }
    private var typed: [Character] { Array(input) }
    private var hasMistake: Bool { zip(typed, target).contains { $0 != $1 } }
    private var next: Character? { !hasMistake && typed.count < target.count ? target[typed.count] : nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(attributed)
                .font(.system(size: 30 * (1 + (scale - 1) * 0.8), weight: .semibold, design: .monospaced)).lineSpacing(10)
                .frame(maxWidth: .infinity, alignment: .leading)
            waveform
            hint
            KeyboardDiagram(active: next)
            HandsView(active: next.map { Keymap.fingers(for: $0) } ?? [])
                .scaleEffect(0.85).frame(maxWidth: .infinity).frame(height: 96)
            HStack {
                Button { reset() } label: {
                    Label("Restart", systemImage: "arrow.counterclockwise").font(.system(size: 14, weight: .bold, design: .rounded))
                        .padding(.horizontal, 16).padding(.vertical, 9).background(Clay.ink.opacity(0.1), in: Capsule())
                }.buttonStyle(ClayPress()).keyboardShortcut("r", modifiers: .command)
                Button { SoundFX.shared.play(.bell, volume: 0.6); Speaker.shared.say(spokenHint, force: true) } label: {
                    Label("Hear hint", systemImage: "speaker.wave.2.fill").font(.system(size: 14, weight: .bold, design: .rounded))
                        .padding(.horizontal, 16).padding(.vertical, 9).background(Clay.sky.opacity(0.85), in: Capsule())
                }.buttonStyle(ClayPress())
                Spacer()
                Text("Backspace fixes mistakes").font(.system(size: 13, design: .rounded)).opacity(0.55)
            }
            TextField("", text: $input).textFieldStyle(.plain).opacity(0.01).frame(width: 2, height: 2)
                .focused($focused).disabled(done)
                .onChange(of: input) { old, new in record(old: old, new: new) }
        }
        .foregroundStyle(Clay.ink)
        .contentShape(Rectangle())
        .onTapGesture { focused = true }
        .onAppear { focused = true; Speaker.shared.say("Let's go! " + spokenHint) }
        .onChange(of: hasMistake) { _, bad in if bad { Speaker.shared.say("Oopsie! Press backspace and try again!") } }
        .onDisappear { Speaker.shared.stop() }
    }

    private var attributed: AttributedString {
        var out = AttributedString()
        for (index, ch) in target.enumerated() {
            var part = AttributedString(String(ch))
            if index < typed.count {
                if typed[index] == ch { part.foregroundColor = Clay.ink }
                else { part.foregroundColor = Color(red: 0.88, green: 0.22, blue: 0.24); part.underlineStyle = .single }
            } else {
                part.foregroundColor = Clay.ink.opacity(0.35)
            }
            if index == typed.count { part.backgroundColor = Clay.lime.opacity(0.8) }
            out.append(part)
        }
        return out
    }

    private var waveform: some View {
        HStack(alignment: .center, spacing: 2) {
            ForEach(0..<target.count, id: \.self) { index in
                let h = 10 + CGFloat((sin(Double(index) * 1.7) + sin(Double(index) * 0.6) + 2) * 7)
                let color: Color = index < typed.count
                    ? (typed[index] == target[index] ? Clay.ink : Clay.coral)
                    : (index == typed.count ? Clay.sky : Clay.ink.opacity(0.15))
                Capsule().fill(color).frame(maxWidth: .infinity).frame(height: h)
            }
        }
        .frame(height: 38)
        .animation(.easeOut(duration: 0.12), value: typed.count)
    }

    private var hintText: String {
        if hasMistake { return "Backspace, then try that key again" }
        if let n = next, let info = Keymap.info(n), let finger = Keymap.fingerOf[info.key] {
            let name = n == " " ? "space" : String(n)
            return "Next: \(name)  ·  \(finger.label)\(info.shift ? " + Shift" : "")"
        }
        return done ? "Nice!" : "Type the line above"
    }

    private var spokenHint: String {
        if hasMistake { return "Oops! Press backspace, then try that key again." }
        if let n = next, let info = Keymap.info(n), let finger = Keymap.fingerOf[info.key] {
            let name = n == " " ? "the space bar" : "the letter \(n)"
            return "Press \(name) with your \(finger.label)\(info.shift ? " and hold shift" : "")."
        }
        return done ? "Nice!" : "Type the line above."
    }

    private var hint: some View {
        let text = hintText
        return Text(text).font(.system(size: 15 * scale, weight: .bold, design: .rounded))
            .foregroundStyle(hasMistake ? Color(red: 0.88, green: 0.22, blue: 0.24) : Clay.ink.opacity(0.7))
    }

    private func record(old: String, new: String) {
        guard !done else { return }
        if new.count > prompt.count { input = String(new.prefix(prompt.count)); return }
        if started == nil && !new.isEmpty { started = Date() }
        let before = Array(old), after = Array(new)
        let common = zip(before, after).prefix(while: { $0 == $1 }).count
        if after.count > common {
            var slipped = false
            for index in common..<after.count {
                attempts += 1
                if index >= target.count || after[index] != target[index] { errors += 1; slipped = true }
            }
            SoundFX.shared.play(slipped ? .wrong : (after.last == " " ? .space : (after.count % 2 == 0 ? .key : .keyAlt)))
        }
        guard new == prompt, let started else { return }
        done = true
        SoundFX.shared.play(.ding)
        let elapsed = max(Date().timeIntervalSince(started), 0.1)
        let wpm = Int((Double(prompt.count) / 5) / (elapsed / 60))
        let accuracy = attempts == 0 ? 100 : Int(Double(attempts - errors) / Double(attempts) * 100)
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(0.5))
            onFinish(accuracy, wpm)
        }
    }

    private func reset() {
        input = ""; started = nil; attempts = 0; errors = 0; done = false; focused = true
    }
}

// MARK: - Result

struct ResultView: View {
    let lesson: Lesson
    @AppStorage("textScale") private var scale = 1.25
    let results: [(accuracy: Int, wpm: Int)]
    let onNext: () -> Void
    let onClose: () -> Void
    @State private var shown = 0
    @State private var rain = false

    private var accuracy: Int { results.isEmpty ? 100 : results.map(\.accuracy).reduce(0, +) / results.count }
    private var wpm: Int { results.isEmpty ? 0 : results.map(\.wpm).reduce(0, +) / results.count }
    private var stars: Int { results.isEmpty ? 3 : (accuracy >= 97 ? 3 : (accuracy >= 90 ? 2 : 1)) }

    var body: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 0)
            Text("Lesson complete!").font(.display(44)).tracking(-1)
            HStack(spacing: 14) {
                ForEach(0..<3, id: \.self) { index in
                    let on = index < stars && index < shown
                    Candy(color: CandyPalette.colors[index % 3], size: 62, earned: on)
                        .rotationEffect(.degrees(on ? [-8.0, 0, 8][index % 3] : -35))
                        .scaleEffect(on ? 1 : 0.3)
                        .overlay { if on { CandyBurst(radius: 130).allowsHitTesting(false) } }
                        .animation(.spring(response: 0.5, dampingFraction: 0.42), value: shown)
                }
            }
            if !results.isEmpty {
                HStack(spacing: 40) {
                    stat("\(wpm)", "WPM"); stat("\(accuracy)%", "ACCURACY")
                }
            }
            Text(message).font(.system(size: 18 * scale, design: .rounded)).opacity(0.75).multilineTextAlignment(.center)
            HStack(spacing: 14) {
                Button(action: onClose) {
                    Text("Back to Learn").font(.system(size: 16, weight: .bold, design: .rounded))
                        .padding(.horizontal, 24).padding(.vertical, 12).background(Clay.ink.opacity(0.1), in: Capsule())
                }.buttonStyle(ClayPress())
                if Curriculum.next(after: lesson.id) != nil {
                    Button(action: onNext) {
                        Text("Next lesson  →").font(.system(size: 17, weight: .bold, design: .rounded))
                            .padding(.horizontal, 30).padding(.vertical, 13)
                            .background(Clay.ink, in: Capsule()).foregroundStyle(Clay.lime)
                    }.buttonStyle(ClayPress()).keyboardShortcut(.defaultAction)
                }
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(Clay.ink)
        .frame(maxWidth: .infinity)
        .overlay { if rain { CandyRain().transition(.opacity) } }
        .onAppear { Speaker.shared.say("Woohoo! Lesson complete! " + message) }
        .onDisappear { Speaker.shared.stop() }
        .task {
            for i in 1...3 {
                try? await Task.sleep(for: .seconds(0.35)); shown = i
                if i <= stars { SoundFX.shared.play(.star, volume: 0.8 + Float(i) * 0.07) }
            }
            if stars == 3 { try? await Task.sleep(for: .seconds(0.25)); SoundFX.shared.play(.win); rain = true }
        }
    }

    private var message: String {
        switch stars {
        case 3: "Beautiful. Clean and accurate. Woolly is doing a little dance."
        case 2: "Solid work. A touch more accuracy and you will earn all three candies."
        default: "You finished it, and that is what counts. Slow down a little and let accuracy lead."
        }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.display(46)).monospacedDigit()
            Text(label).font(.system(size: 12, weight: .bold, design: .monospaced)).tracking(1.5).opacity(0.6)
        }
    }
}
