import SwiftUI

extension Font {
    /// Fat, round lettering for the youngest screens.
    static func kid(_ size: CGFloat) -> Font { .system(size: size, weight: .black, design: .rounded) }
}

/// The warm-up: five candy balloons, one letter each. Any letter that is still up can be popped,
/// in any order, so there is no wrong way to finish.
struct CandyPop {
    let letters: [Character] = Array("candy")
    private(set) var popped: Set<Int> = []

    var next: Character? { letters.indices.first { !popped.contains($0) }.map { letters[$0] } }
    var done: Bool { popped.count == letters.count }

    mutating func pop(at index: Int) -> Bool {
        guard letters.indices.contains(index) else { return false }
        return popped.insert(index).inserted
    }

    mutating func press(_ key: Character) -> Bool {
        let key = Character(key.lowercased())
        guard let index = letters.indices.first(where: { letters[$0] == key && !popped.contains($0) }) else { return false }
        return pop(at: index)
    }
}

/// How fast a child feels, shown as an animal. The number behind it is never shown here.
struct SpeedPal {
    let emoji: String, title: String, goal: Int, experience: String
    static let all = [
        SpeedPal(emoji: "🐢", title: "Slow", goal: 10, experience: Answers.experiences[0]),
        SpeedPal(emoji: "🐰", title: "Hoppy", goal: 20, experience: Answers.experiences[1]),
        SpeedPal(emoji: "🚀", title: "Zoom!", goal: 35, experience: Answers.experiences[3]),
    ]
}

/// First run, led by Woolly: name, pop some candy, pick two pictures, play.
struct OnboardingView: View {
    let onDone: () -> Void
    @AppStorage("firstName") private var savedName = ""
    @AppStorage("purpose") private var purpose = ""
    @AppStorage("experience") private var experience = ""
    @AppStorage("goalWPM") private var goalWPM = 0

    enum Step: Int { case name, pop, fun, speed, party }
    @State private var step = Step.name
    @State private var name = ""
    @State private var keys = ""
    @State private var game = CandyPop()
    @State private var wobble: CGFloat = 0
    @FocusState private var nameFocused: Bool
    @FocusState private var keysFocused: Bool

    private static let colors: [Color] = [Clay.coral, Clay.sun, Clay.lime, Clay.sky, Clay.lilac]
    private static let funNames = ["Rocket", "Sunny", "Pickle", "Bubbles", "Ziggy", "Waffles", "Comet", "Noodle"]
    private static let fun: [(emoji: String, title: String, purpose: String)] = [
        ("🎮", "Games", Answers.purposes[1]), ("⚡️", "Go fast", Answers.purposes[0]),
        ("🎒", "School", Answers.purposes[3]), ("🥳", "Just play", Answers.purposes[4])]

    var body: some View {
        ZStack {
            KidMeadow()
            VStack(spacing: 0) {
                topBar
                Spacer(minLength: 0)
                ZStack {
                    page.id(step).transition(.scale(scale: 0.7).combined(with: .opacity))
                }
                .animation(.spring(response: 0.5, dampingFraction: 0.65), value: step)
                Spacer(minLength: 0)
            }
            .padding(24)
            if step == .party { CandyRain(count: 44, duration: 5).allowsHitTesting(false) }
        }
        .foregroundStyle(Clay.ink)
        .onAppear { speak() }
        .task(id: step) {
            // Asking for focus while a page is still sliding in is ignored, so ask again once it has landed.
            for delay in [0.05, 0.4, 0.8] {
                try? await Task.sleep(for: .seconds(delay))
                guard !Task.isCancelled else { return }
                focusPage()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in focusPage() }
        .onChange(of: step) { _, new in
            SoundFX.shared.play(new == .party ? .win : .swish)
            speak()
        }
    }

    private var topBar: some View {
        HStack {
            if step != .name && step != .party {
                Button(action: back) {
                    Image(systemName: "arrow.left").font(.system(size: 20, weight: .black))
                        .frame(width: 48, height: 48).background(.white, in: Circle())
                }
                .buttonStyle(ClayPress()).accessibilityLabel("Back")
            }
            Spacer()
            AudioControls()
        }
        .frame(height: 48)
    }

    @ViewBuilder private var page: some View {
        switch step {
        case .name: namePage
        case .pop: popPage
        case .fun:
            VStack(spacing: 34) {
                woolly("What sounds fun?")
                HStack(spacing: 20) {
                    ForEach(Array(Self.fun.enumerated()), id: \.offset) { i, item in
                        PictureCard(number: i + 1, emoji: item.emoji, title: item.title, color: Self.colors[i]) {
                            guard step == .fun else { return }   // only the first picture counts
                            purpose = item.purpose; step = .speed
                        }
                    }
                }
            }
        case .speed:
            VStack(spacing: 34) {
                woolly("How fast are your fingers?")
                HStack(spacing: 26) {
                    ForEach(Array(SpeedPal.all.enumerated()), id: \.offset) { i, pal in
                        PictureCard(number: i + 1, emoji: pal.emoji, title: pal.title,
                                    color: [Clay.lime, Clay.sun, Clay.coral][i], width: 220) {
                            guard step == .speed else { return }
                            goalWPM = pal.goal; experience = pal.experience; step = .party
                        }
                    }
                }
            }
        case .party:
            VStack(spacing: 26) {
                WoollyMascot(size: 230, talking: true)
                sticker("Yay, \(savedName)!", size: 76)
                bigButton("Play!", color: Clay.lime, action: onDone).keyboardShortcut(.defaultAction)
            }
        }
    }

    // MARK: Name

    private var namePage: some View {
        VStack(spacing: 36) {
            woolly("Hi! What’s your name?")
            nameKeys
                .frame(height: 100)
                .background {
                    TextField("Your name", text: $name).textFieldStyle(.plain)
                        .opacity(0.01).frame(width: 2, height: 2)
                        .focused($nameFocused)
                        .onSubmit(saveName)
                }
                .contentShape(Rectangle())
                .onTapGesture { nameFocused = true }
            HStack(spacing: 18) {
                bigButton("🎲", color: Clay.sun) {
                    name = Self.funNames.filter { $0 != name }.randomElement() ?? "Sunny"
                    nameFocused = true
                }
                .accessibilityLabel("Pick a silly name for me")
                bigButton("Go!", color: Clay.lime, action: saveName)
                    .opacity(cleanName.isEmpty ? 0.45 : 1)
                    .disabled(cleanName.isEmpty)
            }
        }
        .onChange(of: name) { old, new in
            if new.count > 14 { name = String(new.prefix(14)) }
            if new.count > old.count { SoundFX.shared.play(new.count % 2 == 0 ? .key : .keyAlt) }
        }
    }

    /// Every letter lands as its own chunky key. Empty dashed slots show where letters go.
    private var nameKeys: some View {
        let letters = Array(name)
        let slots = max(5, min(14, letters.count + 1))
        let size = min(84, 800 / CGFloat(slots) - 10)
        return HStack(spacing: 10) {
            ForEach(0..<slots, id: \.self) { i in
                if i < letters.count {
                    KidKey(letter: String(letters[i]), color: Self.colors[i % Self.colors.count], size: size)
                        .transition(.scale(scale: 0.2).combined(with: .opacity))
                } else {
                    RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                        .fill(.white.opacity(i == letters.count ? 0.85 : 0.4))
                        .overlay(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                            .strokeBorder(i == letters.count ? Clay.coral : .white, style: StrokeStyle(lineWidth: 4, dash: [9, 7])))
                        .frame(width: size, height: size)
                }
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.5), value: name)
        .accessibilityHidden(true)
    }

    private var cleanName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func saveName() {
        guard step == .name, !cleanName.isEmpty else { return }
        savedName = cleanName
        game = CandyPop()
        step = .pop
    }

    // MARK: Candy pop

    private var popPage: some View {
        VStack(spacing: 24) {
            woolly(game.done ? "Yummy!" : "Pop the candy!")
            HStack(spacing: 22) {
                ForEach(game.letters.indices, id: \.self) { i in
                    let gone = game.popped.contains(i)
                    Button { popped(game.pop(at: i)) } label: {
                        Balloon(letter: String(game.letters[i]).uppercased(), color: Self.colors[i], next: game.next == game.letters[i])
                            .opacity(gone ? 0 : 1).scaleEffect(gone ? 1.5 : 1)
                            .animation(.easeOut(duration: 0.16), value: gone)
                    }
                    .buttonStyle(.plain).disabled(gone)
                    .accessibilityLabel("Candy \(String(game.letters[i]).uppercased())")
                    .overlay { if gone { CandyBurst(count: 12, radius: 110, life: 0.9).allowsHitTesting(false) } }
                }
            }
            .modifier(Shake(animatableData: wobble))
            KeyboardDiagram(active: game.next).frame(width: 600)
                .padding(18)
                .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(.white.opacity(0.75)))
        }
        .background {
            TextField("", text: $keys).textFieldStyle(.plain).opacity(0.01).frame(width: 2, height: 2).focused($keysFocused)
        }
        .onChange(of: keys) { _, new in
            guard let key = new.last else { return }
            keys = ""
            popped(game.press(key))
        }
    }

    private func popped(_ hit: Bool) {
        keysFocused = true
        guard hit else {
            SoundFX.shared.play(.boop)
            withAnimation(.easeOut(duration: 0.35)) { wobble += 1 }
            return
        }
        SoundFX.shared.play(.coin)
        guard game.done else { return }
        Task {
            try? await Task.sleep(for: .seconds(1.1))
            if step == .pop { step = .fun }
        }
    }

    // MARK: Pieces

    /// Typing always works without clicking first.
    private func focusPage() {
        if step == .name && !nameFocused { nameFocused = true }
        if step == .pop && !keysFocused { keysFocused = true }
    }

    private func back() {
        switch step {
        case .pop: name = savedName; step = .name
        case .fun: game = CandyPop(); step = .pop
        case .speed: step = .fun
        default: break
        }
    }

    private func speak() {
        let line: String
        switch step {
        case .name: line = "Hi! I'm Woolly. What's your name?"
        case .pop: line = "Hi \(savedName)! Press the letters to pop the candy!"
        case .fun: line = "What sounds fun? Games, going fast, school, or just play?"
        case .speed: line = "How fast are your fingers? Slow like a turtle, hoppy like a bunny, or zoom like a rocket?"
        case .party: line = "Yay, \(savedName)! Let's play!"
        }
        Speaker.shared.say(line)
    }

    /// Woolly on the left, talking in a big round bubble.
    private func woolly(_ line: String) -> some View {
        HStack(spacing: 26) {
            WoollyMascot(size: 150, talking: true)
            Text(line).font(.kid(42)).multilineTextAlignment(.leading)
                .fixedSize()
                .padding(.horizontal, 34).padding(.vertical, 24)
                .background {
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 9).fill(.white).frame(width: 34, height: 34)
                            .rotationEffect(.degrees(45)).offset(x: -12)
                        RoundedRectangle(cornerRadius: 38, style: .continuous).fill(.white)
                    }
                    .compositingGroup()
                    .shadow(color: Clay.ink.opacity(0.16), radius: 0, y: 7)
                }
        }
    }

    private func sticker(_ text: String, size: CGFloat) -> some View {
        Text(text).font(.kid(size)).lineLimit(1).minimumScaleFactor(0.5)
            .padding(.horizontal, 40).padding(.vertical, 12)
            .background(Capsule().fill(.white).shadow(color: Clay.ink.opacity(0.16), radius: 0, y: 7))
            .rotationEffect(.degrees(-3))
    }

    private func bigButton(_ title: String, color: Color, action: @escaping () -> Void) -> some View {
        Button { SoundFX.shared.play(.pop); action() } label: {
            Text(title).font(.kid(36)).padding(.horizontal, 44).frame(height: 82).clay(color, radius: 41)
        }
        .buttonStyle(ClayPress())
    }
}

// MARK: - Toys

struct KidKey: View {
    let letter: String
    let color: Color
    var size: CGFloat = 80
    var body: some View {
        Text(letter.uppercased()).font(.kid(size * 0.56)).foregroundStyle(Clay.ink)
            .frame(width: size, height: size).clay(color, radius: size * 0.28)
    }
}

/// A round candy balloon with a letter on it. The next one to press bounces.
private struct Balloon: View {
    let letter: String
    let color: Color
    let next: Bool
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            ZStack {
                Capsule().fill(.white).frame(width: 6, height: 54).offset(y: 70)
                Circle().fill(RadialGradient(colors: [color.tinted(0.5), color, color.tinted(-0.12)],
                                             center: .init(x: 0.32, y: 0.26), startRadius: 2, endRadius: 100))
                Ellipse().fill(.white.opacity(0.6)).frame(width: 28, height: 16).rotationEffect(.degrees(-32)).offset(x: -26, y: -32)
                Text(letter).font(.kid(58)).foregroundStyle(Clay.ink)
            }
            .frame(width: 112, height: 112)
            .overlay(Circle().stroke(.white, lineWidth: next ? 7 : 0))
            .padding(.bottom, 40)
            .offset(y: next ? -abs(sin(t * 4)) * 14 : 0)
        }
        .contentShape(Rectangle())
    }
}

/// A picture to press. Number keys work too.
private struct PictureCard: View {
    let number: Int
    let emoji: String
    let title: String
    let color: Color
    var width: CGFloat = 185
    let pick: () -> Void
    @State private var hovered = false
    @State private var picked = false

    var body: some View {
        Button {
            guard !picked else { return }
            picked = true
            SoundFX.shared.play(.pop)
            Task { try? await Task.sleep(for: .seconds(0.5)); pick() }
        } label: {
            VStack(spacing: 12) {
                Text(emoji).font(.system(size: 88)).rotationEffect(.degrees(hovered ? -8 : 0))
                Text(title).font(.kid(28)).lineLimit(1).minimumScaleFactor(0.7)
            }
            .frame(width: width, height: 210).clay(color, radius: 44)
            .overlay(RoundedRectangle(cornerRadius: 44, style: .continuous).stroke(.white, lineWidth: hovered || picked ? 7 : 0))
            .scaleEffect(picked ? 1.12 : (hovered ? 1.05 : 1))
            .overlay { if picked { CandyBurst(count: 16, radius: 170, life: 0.9).allowsHitTesting(false) } }
            .animation(.spring(response: 0.28, dampingFraction: 0.5), value: hovered)
            .animation(.spring(response: 0.28, dampingFraction: 0.5), value: picked)
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0; if $0 { SoundFX.shared.play(.hover) } }
        .keyboardShortcut(KeyEquivalent(Character("\(number)")), modifiers: [])
        .accessibilityLabel(title)
    }
}

// MARK: - Scene

/// Sunny toy meadow: smiling sun, rainbow, fat clouds, bright round hills and flowers.
struct KidMeadow: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
            Canvas { context, size in
                Self.paint(&context, size: size, t: timeline.date.timeIntervalSinceReferenceDate)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private static func dot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
    }

    private static func paint(_ c: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        c.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
            Gradient(colors: [Color(red: 0.36, green: 0.78, blue: 0.99), Color(red: 0.80, green: 0.95, blue: 1)]),
            startPoint: .zero, endPoint: CGPoint(x: 0, y: h * 0.75)))

        // rainbow, rising from behind the hills
        let bands: [Color] = [Clay.coral, Clay.sun, Clay.lime, Color(red: 0.36, green: 0.66, blue: 0.98), Clay.lilac]
        for (i, band) in bands.enumerated() {
            c.stroke(dot(w * 0.5, h * 0.98, w * 0.47 - CGFloat(i) * 21), with: .color(band.opacity(0.55)), lineWidth: 22)
        }

        // fat clouds, evenly spaced, passing behind the sun
        for (i, cloud) in [(0.12, 1.0), (0.07, 0.75), (0.22, 1.15)].enumerated() {
            let span = Double(w) + 320
            let x = CGFloat((span * Double(i) / 3 + t * 8).truncatingRemainder(dividingBy: span)) - 160
            let y = h * cloud.0, s = cloud.1
            var puff = Path()
            for p in [(-52.0, 8.0, 30.0), (-16, -12, 40), (28, -4, 34), (58, 12, 24)] {
                puff.addPath(dot(x + p.0 * s, y + p.1 * s, p.2 * s))
            }
            c.fill(puff, with: .color(.white.opacity(0.95)))
        }

        // sun with slowly turning rays and a smile
        let sx = w * 0.09, sy = h * 0.2
        for i in 0..<12 {
            let a = Double(i) / 12 * 2 * .pi + t * 0.15
            var ray = Path()
            ray.move(to: CGPoint(x: sx + cos(a) * 62, y: sy + sin(a) * 62))
            ray.addLine(to: CGPoint(x: sx + cos(a) * 78, y: sy + sin(a) * 78))
            c.stroke(ray, with: .color(Clay.sun), style: StrokeStyle(lineWidth: 11, lineCap: .round))
        }
        c.fill(dot(sx, sy, 50), with: .color(Clay.sun))
        c.fill(dot(sx - 16, sy - 7, 5), with: .color(Clay.ink))
        c.fill(dot(sx + 16, sy - 7, 5), with: .color(Clay.ink))
        c.fill(dot(sx - 28, sy + 7, 7), with: .color(Clay.coral.opacity(0.7)))
        c.fill(dot(sx + 28, sy + 7, 7), with: .color(Clay.coral.opacity(0.7)))
        var smile = Path()
        smile.addArc(center: CGPoint(x: sx, y: sy + 3), radius: 14, startAngle: .degrees(20), endAngle: .degrees(160), clockwise: false)
        c.stroke(smile, with: .color(Clay.ink), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))

        // round hills
        c.fill(Path(ellipseIn: CGRect(x: -w * 0.25, y: h * 0.70, width: w * 0.95, height: h * 0.9)), with: .color(Color(red: 0.55, green: 0.86, blue: 0.42)))
        c.fill(Path(ellipseIn: CGRect(x: w * 0.38, y: h * 0.74, width: w * 0.95, height: h * 0.9)), with: .color(Color(red: 0.47, green: 0.81, blue: 0.39)))
        c.fill(Path(ellipseIn: CGRect(x: -w * 0.2, y: h * 0.87, width: w * 1.4, height: h * 0.7)), with: .color(Color(red: 0.63, green: 0.90, blue: 0.40)))

        // flowers swaying along the front
        let petals: [Color] = [Clay.coral, .white, Clay.lilac, Clay.sun, .white, Clay.coral, Clay.lilac]
        for (i, petal) in petals.enumerated() {
            let x = w * (0.05 + CGFloat(i) * 0.15) + sin(t * 1.3 + Double(i)) * 3
            let y = h * (i % 2 == 0 ? 0.95 : 0.925)
            for k in 0..<5 {
                let a = Double(k) / 5 * 2 * .pi
                c.fill(dot(x + cos(a) * 9, y + sin(a) * 9, 7.5), with: .color(petal))
            }
            c.fill(dot(x, y, 6), with: .color(petal == Clay.sun ? .white : Clay.sun))
        }
    }
}
