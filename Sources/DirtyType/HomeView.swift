import SwiftUI
import AppKit

// MARK: - Clay palette & helpers

enum Clay {
    static let ink = Color(red: 0.06, green: 0.20, blue: 0.14)
    static let lime = Color(red: 0.78, green: 0.88, blue: 0.20)
    static let sky = Color(red: 0.42, green: 0.76, blue: 0.95)
    static let coral = Color(red: 1.00, green: 0.56, blue: 0.45)
    static let sun = Color(red: 1.00, green: 0.80, blue: 0.25)
    static let cream = Color(red: 0.96, green: 0.955, blue: 0.94)
}

extension Color {
    /// Positive values mix toward white, negative toward black.
    func tinted(_ amount: Double) -> Color {
        let base = NSColor(self).usingColorSpace(.sRGB) ?? .gray
        let target: NSColor = amount >= 0 ? .white : .black
        return Color(nsColor: base.blended(withFraction: CGFloat(abs(amount)), of: target) ?? base)
    }
}

extension View {
    /// Soft, thick-edged clay surface. Shadows live on the background only, so text never ghosts.
    func clay(_ color: Color, radius: CGFloat = 30) -> some View {
        background {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(LinearGradient(colors: [color.tinted(0.28), color], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .stroke(LinearGradient(colors: [.white.opacity(0.6), .clear], startPoint: .topLeading, endPoint: .center), lineWidth: 2.5)
                )
                .shadow(color: color.tinted(-0.45), radius: 0, x: 0, y: 7)
                .shadow(color: .black.opacity(0.16), radius: 16, x: 0, y: 14)
        }
    }

    func softGlow() -> some View {
        shadow(color: Color(red: 0.02, green: 0.22, blue: 0.14).opacity(0.45), radius: 10, x: 0, y: 4)
    }
}

struct ClayPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .offset(y: configuration.isPressed ? 4 : 0)
            .animation(.spring(response: 0.22, dampingFraction: 0.7), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed { SoundFX.shared.play(.click) }
            }
    }
}

struct Shake: GeometryEffect {
    var animatableData: CGFloat
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 9 * sin(animatableData * .pi * 4), y: 0))
    }
}

// MARK: - Backdrop

struct ClayBackdrop: View {
    var showProps = true
    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                ZStack {
                    Canvas { context, size in Self.paint(&context, size: size, t: t) }
                    if showProps { props(in: geo.size, t: t) }
                }
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private func props(in size: CGSize, t: Double) -> some View {
        let keys: [(String, Color, Double, Double)] = [
            ("T", Clay.coral, 0.20, 0.15), ("Y", Clay.lime, 0.32, 0.10),
            ("P", Clay.sky, 0.44, 0.16), ("E", Clay.sun, 0.56, 0.11)]
        let balls: [(Color, CGFloat, Double, Double)] = [
            (Clay.coral, 34, 0.80, 0.235), (Clay.sky, 26, 0.845, 0.262), (Clay.sun, 30, 0.89, 0.228)]
        let cycle = t.truncatingRemainder(dividingBy: 5.5)
        return ZStack {
            ForEach(Array(keys.enumerated()), id: \.offset) { index, key in
                // Each key dips in turn, like someone typing T-Y-P-E.
                let d = cycle - (0.3 + Double(index) * 0.32)
                let press = (d > 0 && d < 0.3) ? sin(d / 0.3 * .pi) : 0
                ClayKey(letter: key.0, color: key.1, size: 62)
                    .scaleEffect(1 - 0.07 * press)
                    .rotationEffect(.degrees(sin(t * 0.9 + Double(index)) * 4))
                    .position(x: size.width * key.2,
                              y: size.height * key.3 + sin(t * 1.2 + Double(index) * 1.4) * 6 + press * 12)
            }
            ForEach(Array(balls.enumerated()), id: \.offset) { index, ball in
                Candy(color: ball.0, size: ball.1 * 0.95)
                    .rotationEffect(.degrees(sin(t * 1.1 + Double(index) * 1.7) * 14 + [-12.0, 8, -4][index % 3]))
                    .shadow(color: .black.opacity(0.18), radius: 6, x: 0, y: 8)
                    .position(x: size.width * ball.2, y: size.height * ball.3 + sin(t * 1.5 + Double(index) * 2) * 5)
            }
        }
    }

    private static func rnd(_ i: Int) -> Double {
        let x = sin(Double(i) * 12.9898) * 43758.5453
        return x - floor(x)
    }


    // MARK: Trees

    private static func pine(_ c: inout GraphicsContext, x: CGFloat, base: CGFloat, s: CGFloat, sway: CGFloat) {
        c.fill(Path(ellipseIn: CGRect(x: x - 36 * s, y: base - 7 * s, width: 72 * s, height: 16 * s)), with: .color(.black.opacity(0.18)))
        c.fill(Path(roundedRect: CGRect(x: x - 6 * s, y: base - 26 * s, width: 12 * s, height: 28 * s), cornerRadius: 5 * s),
               with: .color(Color(red: 0.52, green: 0.36, blue: 0.24)))
        let tiers: [Color] = [Color(red: 0.09, green: 0.44, blue: 0.36), Color(red: 0.14, green: 0.54, blue: 0.42), Color(red: 0.21, green: 0.64, blue: 0.49)]
        for i in 0..<3 {
            let fi = CGFloat(i)
            let hw = (36 - fi * 8) * s
            let yBase = base - (16 + fi * 27) * s
            let apexY = yBase - 46 * s
            let apexX = x + sway * (fi + 1) * 1.3 * s
            var tri = Path()
            tri.move(to: CGPoint(x: x - hw, y: yBase))
            tri.addLine(to: CGPoint(x: x + hw, y: yBase))
            tri.addLine(to: CGPoint(x: apexX, y: apexY))
            tri.closeSubpath()
            c.fill(tri, with: .color(tiers[i]))
            c.stroke(tri, with: .color(tiers[i]), style: StrokeStyle(lineWidth: 12 * s, lineJoin: .round))
            c.fill(Path(ellipseIn: CGRect(x: x - hw * 0.62, y: yBase - 30 * s, width: hw * 0.32, height: 14 * s)), with: .color(.white.opacity(0.14)))
        }
    }

    private static func leafy(_ c: inout GraphicsContext, x: CGFloat, base: CGFloat, s: CGFloat, sway: CGFloat) {
        c.fill(Path(ellipseIn: CGRect(x: x - 38 * s, y: base - 7 * s, width: 76 * s, height: 16 * s)), with: .color(.black.opacity(0.18)))
        c.fill(Path(roundedRect: CGRect(x: x - 7 * s, y: base - 44 * s, width: 14 * s, height: 46 * s), cornerRadius: 6 * s),
               with: .color(Color(red: 0.52, green: 0.36, blue: 0.24)))
        let ox = sway * 2.5 * s
        let blobs: [(CGFloat, CGFloat, CGFloat)] = [(0, -78, 27), (-25, -60, 23), (25, -60, 23), (0, -52, 26)]
        for b in blobs {
            c.fill(Path(ellipseIn: CGRect(x: x + ox + (b.0 - b.2) * s, y: base + (b.1 - b.2 + 5) * s, width: b.2 * 2 * s, height: b.2 * 2 * s)),
                   with: .color(Color(red: 0.14, green: 0.46, blue: 0.28)))
        }
        for b in blobs {
            c.fill(Path(ellipseIn: CGRect(x: x + ox + (b.0 - b.2) * s, y: base + (b.1 - b.2) * s, width: b.2 * 2 * s, height: b.2 * 2 * s)),
                   with: .color(Color(red: 0.27, green: 0.64, blue: 0.34)))
        }
        c.fill(Path(ellipseIn: CGRect(x: x + ox - 22 * s, y: base - 96 * s, width: 22 * s, height: 16 * s)), with: .color(Color(red: 0.55, green: 0.82, blue: 0.45).opacity(0.7)))
    }


    // MARK: Animals

    private static func bird(_ c: inout GraphicsContext, x: CGFloat, y: CGFloat, s: CGFloat, flap: CGFloat) {
        let ink = Color(red: 0.10, green: 0.28, blue: 0.30)
        var wings = Path()
        wings.move(to: CGPoint(x: x - 16 * s, y: y - flap * 9 * s))
        wings.addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: x - 8 * s, y: y - 7 * s - flap * 6 * s))
        wings.addQuadCurve(to: CGPoint(x: x + 16 * s, y: y - flap * 9 * s), control: CGPoint(x: x + 8 * s, y: y - 7 * s - flap * 6 * s))
        c.stroke(wings, with: .color(ink), style: StrokeStyle(lineWidth: 3.4 * s, lineCap: .round, lineJoin: .round))
        c.fill(Path(ellipseIn: CGRect(x: x - 3 * s, y: y - 2 * s, width: 6 * s, height: 6 * s)), with: .color(ink))
    }

    fileprivate static func goat(_ c: inout GraphicsContext, x: CGFloat, base: CGFloat, s: CGFloat, facing: CGFloat, t: Double, phase: Double) {
        let cream = Color(red: 0.98, green: 0.95, blue: 0.88)
        let shade = Color(red: 0.84, green: 0.78, blue: 0.68)
        let hoof = Color(red: 0.36, green: 0.30, blue: 0.26)
        let graze = CGFloat(max(0, sin(t * 0.8 + phase)))            // head dips to graze
        func fx(_ v: CGFloat) -> CGFloat { x + v * facing * s }
        // shadow
        c.fill(Path(ellipseIn: CGRect(x: x - 30 * s, y: base - 4 * s, width: 60 * s, height: 10 * s)), with: .color(.black.opacity(0.18)))
        // legs
        for lx: CGFloat in [-17, -9, 10, 18] {
            c.fill(Path(roundedRect: CGRect(x: fx(lx) - 2.6 * s, y: base - 17 * s, width: 5.2 * s, height: 17 * s), cornerRadius: 2.4 * s), with: .color(shade))
            c.fill(Path(roundedRect: CGRect(x: fx(lx) - 2.8 * s, y: base - 3 * s, width: 5.6 * s, height: 3.4 * s), cornerRadius: 1.4 * s), with: .color(hoof))
        }
        // tail
        c.fill(Path(ellipseIn: CGRect(x: fx(-27) - 4 * s, y: base - 41 * s, width: 8 * s, height: 7 * s)), with: .color(cream))
        // body
        c.fill(Path(ellipseIn: CGRect(x: x - 26 * s, y: base - 41 * s, width: 52 * s, height: 28 * s)), with: .color(shade))
        c.fill(Path(ellipseIn: CGRect(x: x - 26 * s, y: base - 44 * s, width: 52 * s, height: 28 * s)), with: .color(cream))
        // neck + head
        let hx = fx(30), hy = base - 48 * s + graze * 15 * s
        var neck = Path()
        neck.move(to: CGPoint(x: fx(18), y: base - 38 * s))
        neck.addLine(to: CGPoint(x: hx, y: hy))
        c.stroke(neck, with: .color(cream), style: StrokeStyle(lineWidth: 12 * s, lineCap: .round))
        c.fill(Path(ellipseIn: CGRect(x: hx - 10 * s, y: hy - 8 * s, width: 20 * s, height: 16 * s)), with: .color(cream))
        c.fill(Path(ellipseIn: CGRect(x: hx + (facing > 0 ? 3 : -11) * s, y: hy - 1 * s, width: 8 * s, height: 7 * s)), with: .color(shade))
        // ear, eye, horn, beard
        c.fill(Path(ellipseIn: CGRect(x: hx - (facing > 0 ? 12 : -6) * s, y: hy - 7 * s, width: 7 * s, height: 4 * s)), with: .color(shade))
        c.fill(Path(ellipseIn: CGRect(x: hx + (facing > 0 ? 1 : -4) * s, y: hy - 4 * s, width: 3 * s, height: 3 * s)), with: .color(Color(red: 0.12, green: 0.1, blue: 0.1)))
        var horn = Path()
        horn.move(to: CGPoint(x: hx - facing * 2 * s, y: hy - 7 * s))
        horn.addQuadCurve(to: CGPoint(x: hx - facing * 12 * s, y: hy - 19 * s), control: CGPoint(x: hx - facing * 12 * s, y: hy - 8 * s))
        c.stroke(horn, with: .color(Color(red: 0.86, green: 0.78, blue: 0.58)), style: StrokeStyle(lineWidth: 3.4 * s, lineCap: .round))
        c.fill(Path(ellipseIn: CGRect(x: hx + facing * 5 * s - 2 * s, y: hy + 6 * s, width: 4 * s, height: 7 * s)), with: .color(shade))
    }

    private static func paint(_ c: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        c.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
            Gradient(colors: [Color(red: 0.40, green: 0.76, blue: 0.90), Color(red: 0.80, green: 0.94, blue: 0.97)]),
            startPoint: .zero, endPoint: CGPoint(x: 0, y: h * 0.34)))

        // Soft clouds that drift across
        c.drawLayer { layer in
            layer.addFilter(.blur(radius: 22))
            for (n, cloud) in [(0.12, 0.05, 0.20, 7.0), (0.50, 0.02, 0.26, 4.0), (0.86, 0.07, 0.18, 10.0)].enumerated() {
                let span = w * 1.5
                let x = (w * cloud.0 + t * cloud.3 + Double(n) * 90).truncatingRemainder(dividingBy: span) - w * 0.25
                layer.fill(Path(ellipseIn: CGRect(x: x - w * cloud.2 / 2, y: h * cloud.1, width: w * cloud.2, height: h * 0.06)),
                           with: .color(.white.opacity(0.7)))
            }
        }

        // Birds crossing the sky
        for n in 0..<4 {
            let speed = 14.0 + Double(n) * 5
            let x = (t * speed + Double(n) * w * 0.31).truncatingRemainder(dividingBy: w + 160) - 80
            let y = h * (0.07 + 0.045 * Double(n)) + sin(t * 0.9 + Double(n) * 2) * 9
            bird(&c, x: CGFloat(x), y: CGFloat(y), s: 0.9 - CGFloat(n) * 0.1, flap: CGFloat(sin(t * 9 + Double(n) * 1.7)))
        }

        func hillY(_ x: CGFloat, base: CGFloat, amp: CGFloat, phase: CGFloat) -> CGFloat {
            base + sin(x * 0.0042 + phase) * amp + sin(x * 0.0097 + phase * 1.7) * amp * 0.35
        }
        let layers: [(CGFloat, CGFloat, CGFloat, [Color])] = [
            (h * 0.17, h * 0.035, 0.5, [Color(red: 0.46, green: 0.75, blue: 0.40), Color(red: 0.15, green: 0.53, blue: 0.33)]),
            (h * 0.24, h * 0.045, 2.4, [Color(red: 0.30, green: 0.66, blue: 0.38), Color(red: 0.06, green: 0.42, blue: 0.28)]),
            (h * 0.32, h * 0.04, 4.1, [Color(red: 0.12, green: 0.52, blue: 0.33), Color(red: 0.03, green: 0.30, blue: 0.20)])]
        for (index, layer) in layers.enumerated() {
            var path = Path()
            path.move(to: CGPoint(x: 0, y: h))
            for x in stride(from: CGFloat(0), through: w, by: 4) {
                path.addLine(to: CGPoint(x: x, y: hillY(x, base: layer.0, amp: layer.1, phase: layer.2)))
            }
            path.addLine(to: CGPoint(x: w, y: h))
            path.closeSubpath()
            c.fill(path, with: .linearGradient(Gradient(colors: layer.3),
                                               startPoint: CGPoint(x: 0, y: layer.0 - layer.1),
                                               endPoint: CGPoint(x: 0, y: layer.0 + h * 0.22)))
            // Clay trees sit on the first two hills
            if index < 2 {
                let xs: [CGFloat] = index == 0 ? [0.72, 0.80, 0.94] : [0.78, 0.87, 0.97]
                for (n, f) in xs.enumerated() {
                    let x = w * f
                    let base = hillY(x, base: layer.0, amp: layer.1, phase: layer.2) + 8
                    let s: CGFloat = (index == 0 ? 0.75 : 1.1) * (0.85 + CGFloat(rnd(n + index * 9)) * 0.35)
                    let sway = CGFloat(sin(t * 1.1 + Double(n) * 1.3))
                    if (n + index) % 2 == 0 { pine(&c, x: x, base: base, s: s, sway: sway) }
                    else { leafy(&c, x: x, base: base, s: s, sway: sway) }
                }
            }
            // Small, distant trees scattered along the middle of the hills
            if index < 2 {
                let small: [CGFloat] = index == 0 ? [0.40, 0.52, 0.63, 0.86] : [0.45, 0.56, 0.68, 0.76, 0.92]
                for (n, f) in small.enumerated() {
                    let x = w * f
                    let base = hillY(x, base: layer.0, amp: layer.1, phase: layer.2) + 6
                    let s: CGFloat = 0.32 + CGFloat(rnd(n * 7 + index * 3 + 40)) * 0.14
                    let sway = CGFloat(sin(t * 1.3 + Double(n) * 2.1))
                    if (n + index) % 2 == 0 { leafy(&c, x: x, base: base, s: s, sway: sway) }
                    else { pine(&c, x: x, base: base, s: s, sway: sway) }
                }
            }
        }
        // Goats grazing on the front hill
        let front = layers[2]
        for (gx, scale, face, phase) in [(0.58, CGFloat(0.72), CGFloat(-1), 0.0), (0.66, CGFloat(0.46), CGFloat(-1), 1.7), (0.80, CGFloat(0.62), CGFloat(1), 3.1)] {
            let x = w * gx
            let base = hillY(x, base: front.0, amp: front.1, phase: front.2) + 12
            goat(&c, x: x, base: base, s: scale, facing: face, t: t, phase: phase)
        }
        // Clay grain
        for i in 0..<900 {
            let x = rnd(i) * w, y = h * 0.15 + rnd(i + 5000) * h * 0.85
            let light = rnd(i + 9000) > 0.5
            c.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 1.6, height: 1.6)),
                   with: .color((light ? Color.white : Color.black).opacity(0.05 + rnd(i + 1) * 0.07)))
        }
    }
}

@MainActor
enum AppResources {
    /// Packaged app: Contents/Resources/Logo.png. Development (`swift run`): the SwiftPM resource bundle.
    static let logo: NSImage? = {
        if let url = Bundle.main.url(forResource: "Logo", withExtension: "png") { return NSImage(contentsOf: url) }
        return Bundle.module.url(forResource: "Logo", withExtension: "png").flatMap { NSImage(contentsOf: $0) }
    }()
}

/// App mark: the clay muddy-keyboard logo, loaded from the bundled Logo.png.
struct LogoMark: View {
    var width: CGFloat = 58
    static let image: NSImage? = AppResources.logo
    var body: some View {
        Group {
            if let image = Self.image {
                Image(nsImage: image).resizable().interpolation(.high).scaledToFit()
            } else {
                RoundedRectangle(cornerRadius: width * 0.22, style: .continuous).fill(Clay.lime)
            }
        }
        .frame(width: width, height: width)
        .shadow(color: .black.opacity(0.28), radius: 8, x: 0, y: 8)
        .accessibilityLabel("Dirty Type")
    }
}

struct ClayKey: View {
    let letter: String
    let color: Color
    var size: CGFloat = 56
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.25, style: .continuous)
                .fill(color.tinted(-0.35)).offset(y: size * 0.12)
            RoundedRectangle(cornerRadius: size * 0.25, style: .continuous)
                .fill(LinearGradient(colors: [color.tinted(0.3), color], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(RoundedRectangle(cornerRadius: size * 0.25, style: .continuous)
                    .stroke(LinearGradient(colors: [.white.opacity(0.7), .clear], startPoint: .topLeading, endPoint: .center), lineWidth: 2))
            Text(letter).font(.display(size * 0.46)).foregroundStyle(Clay.ink)
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.18), radius: 8, x: 0, y: 10)
    }
}

struct ClayBall: View {
    let color: Color
    let size: CGFloat
    var body: some View {
        Circle()
            .fill(RadialGradient(colors: [color.tinted(0.45), color, color.tinted(-0.25)],
                                 center: .init(x: 0.3, y: 0.28), startRadius: 1, endRadius: size * 0.9))
            .frame(width: size, height: size)
            .shadow(color: .black.opacity(0.2), radius: 6, x: 0, y: 8)
    }
}

// MARK: - Home

struct HomeView: View {
    let name: String
    let goalWPM: Int
    let completed: Int
    let total: Int
    let upcoming: [String]
    let onLearn: () -> Void
    let onSpeed: () -> Void
    let onGames: () -> Void
    let onProfile: () -> Void

    var body: some View {
        GeometryReader { geo in
            let sheetHeight = max(470, geo.size.height * 0.6)
            ZStack(alignment: .bottom) {
                ClayBackdrop()
                VStack(alignment: .leading, spacing: 6) {
                    (Text("Hello, ") + Text(name).foregroundColor(Clay.lime) + Text(".")).font(.display(60)).tracking(-1.5)
                    Text("What do you want to do today?").font(.custom("IowanOldStyle-Roman", size: 28))
                }
                .foregroundStyle(.white).softGlow()
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 64)
                .padding(.bottom, sheetHeight + 26)
                sheet.frame(height: sheetHeight)
                VStack {
                    HStack {
                        LogoMark(width: 64)
                        Spacer()
                        StreakPill()
                        AudioControls()
                        Button(action: onProfile) {
                            Text("Profile").font(.system(size: 15, weight: .semibold, design: .rounded))
                                .padding(.horizontal, 18).padding(.vertical, 9)
                                .background(.white.opacity(0.9), in: Capsule()).foregroundStyle(Clay.ink)
                        }.buttonStyle(ClayPress())
                    }
                    .foregroundStyle(.white).softGlow().padding(.horizontal, 36).padding(.top, 20)
                    Spacer()
                }
            }
        }
    }

    private var sheet: some View {
        UnevenRoundedRectangle(topLeadingRadius: 46, topTrailingRadius: 46)
            .fill(Clay.cream)
            .shadow(color: .black.opacity(0.18), radius: 24, x: 0, y: -6)
            .overlay(alignment: .top) {
                VStack(alignment: .leading, spacing: 16) {
                    Text("TODAY").font(.system(size: 13, weight: .bold, design: .monospaced)).tracking(2.5)
                        .foregroundStyle(Clay.ink.opacity(0.7))
                    HStack(spacing: 24) {
                        ClayCard(title: "Learn", subtitle: "Guided lessons, one finger at a time.",
                                 color: Clay.lime, action: onLearn) { HandPlacementArt() } foot: { TrackView(completed: completed, total: total, upcoming: upcoming) }
                        ClayCard(title: "Speed test", subtitle: "Race the clock. Beat your best.",
                                 color: Clay.sky, action: onSpeed) { StopwatchArt() } foot: {
                            VStack(alignment: .leading, spacing: 12) {
                                TypingPreview()
                                Pill(icon: "target", text: goalWPM > 0 ? "Goal: \(goalWPM) WPM" : "Race the clock")
                            }
                        }
                        ClayCard(title: "Games", subtitle: "Pop falling words and hop over rocks.",
                                 color: Clay.coral, action: onGames) { GamepadArt() } foot: {
                            VStack(alignment: .leading, spacing: 12) {
                                GamesPreview()
                                Pill(icon: "play.fill", text: "4 GAMES TO PLAY")
                            }
                        }
                    }
                }
                .padding(.horizontal, 36).padding(.top, 28).padding(.bottom, 30)
            }
            .padding(.horizontal, 28)
    }
}

struct Pill: View {
    let icon: String
    let text: String
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
            Text(text).font(.system(size: 13, weight: .bold, design: .monospaced))
        }
        .padding(.horizontal, 14).padding(.vertical, 8)
        .background(Clay.ink.opacity(0.13), in: Capsule())
    }
}

struct ClayCard<Art: View, Foot: View>: View {
    let title: String
    let subtitle: String
    let color: Color
    let action: () -> Void
    let art: Art
    let foot: Foot
    @State private var hovered = false

    init(title: String, subtitle: String, color: Color, action: @escaping () -> Void,
         @ViewBuilder art: () -> Art, @ViewBuilder foot: () -> Foot) {
        self.title = title; self.subtitle = subtitle; self.color = color; self.action = action
        self.art = art(); self.foot = foot()
    }

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                art.frame(maxWidth: .infinity).frame(height: 92)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.display(34)).tracking(-0.5).lineLimit(1).minimumScaleFactor(0.6)
                    Text(subtitle).font(.system(size: 15, design: .rounded)).opacity(0.8)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                foot
            }
            .foregroundStyle(Clay.ink)
            .padding(22)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .clay(color)
            .contentShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        }
        .buttonStyle(ClayPress())
        .onHover { inside in hovered = inside; if inside { SoundFX.shared.play(.hover) } }
        .offset(y: hovered ? -7 : 0)
        .animation(.spring(response: 0.3, dampingFraction: 0.65), value: hovered)
        .accessibilityLabel("\(title). \(subtitle)")
    }
}

// MARK: - Learn track

struct TrackView: View {
    let completed: Int
    let total: Int
    let upcoming: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("YOUR TRACK").font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(1.2)
                Spacer()
                Text("\(completed) / \(total)").font(.system(size: 12, weight: .bold, design: .monospaced))
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Clay.ink.opacity(0.18))
                    if completed > 0 {
                        Capsule().fill(Clay.ink).frame(width: geo.size.width * CGFloat(completed) / CGFloat(max(total, 1)))
                    }
                }
            }.frame(height: 9)
            if upcoming.isEmpty {
                Text("Track complete. Legend.").font(.system(size: 14, weight: .bold, design: .rounded))
            }
            ForEach(Array(upcoming.enumerated()), id: \.offset) { index, title in
                HStack(spacing: 8) {
                    Image(systemName: index == 0 ? "play.circle.fill" : "circle.dotted")
                    Text(title).font(.system(size: 14, weight: index == 0 ? .bold : .medium, design: .rounded)).lineLimit(1)
                    Spacer(minLength: 0)
                    if index == 0 { Text("Start →").font(.system(size: 12, weight: .bold, design: .rounded)) }
                }
                .padding(.horizontal, 10).padding(.vertical, 6)
                .foregroundStyle(index == 0 ? Clay.lime : Clay.ink)
                .background(Capsule().fill(index == 0 ? Clay.ink : .clear))
                .opacity(index == 0 ? 1 : 0.6)
            }
        }
    }
}

// MARK: - Card art

struct HandPlacementArt: View {
    private let keys: [(String, Color)] = [
        ("A", Clay.coral), ("S", Color(red: 1, green: 0.68, blue: 0.30)), ("D", Clay.sun), ("F", Clay.sky),
        ("J", Clay.sky), ("K", Clay.sun), ("L", Color(red: 1, green: 0.68, blue: 0.30)), (";", Clay.coral)]
    var body: some View {
        HStack(spacing: 5) {
            ForEach(Array(keys.enumerated()), id: \.offset) { index, key in
                ClayKey(letter: key.0, color: key.1, size: 30)
                    .padding(.leading, index == 4 ? 12 : 0)
            }
        }
    }
}

struct StopwatchArt: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            ZStack {
                Capsule().fill(Clay.ink.opacity(0.45)).frame(width: 18, height: 12).offset(y: -58)
                Circle().fill(LinearGradient(colors: [.white, Color(red: 0.86, green: 0.93, blue: 0.97)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 98, height: 98)
                    .overlay(Circle().stroke(Clay.sun, lineWidth: 9))
                    .shadow(color: Clay.sun.tinted(-0.4), radius: 0, x: 0, y: 6)
                    .shadow(color: .black.opacity(0.18), radius: 8, x: 0, y: 10)
                ForEach(0..<12, id: \.self) { tick in
                    Capsule().fill(Clay.ink.opacity(0.5)).frame(width: 3, height: tick % 3 == 0 ? 10 : 6)
                        .offset(y: -32).rotationEffect(.degrees(Double(tick) * 30))
                }
                Capsule().fill(Clay.coral).frame(width: 5, height: 34).offset(y: -17)
                    .rotationEffect(.degrees(t * 120))
                Circle().fill(Clay.ink).frame(width: 10, height: 10)
            }
        }
    }
}

struct GamepadArt: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            ZStack {
                RoundedRectangle(cornerRadius: 34, style: .continuous).fill(Clay.ink.opacity(0.35)).frame(width: 138, height: 76).offset(y: 7)
                RoundedRectangle(cornerRadius: 34, style: .continuous)
                    .fill(LinearGradient(colors: [.white, Color(red: 0.97, green: 0.86, blue: 0.80)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 138, height: 76)
                ZStack {
                    Capsule().fill(Clay.ink).frame(width: 32, height: 11)
                    Capsule().fill(Clay.ink).frame(width: 11, height: 32)
                }.offset(x: -38)
                ClayBall(color: Clay.lime, size: 20).offset(x: 34, y: -9)
                ClayBall(color: Clay.sky, size: 20).offset(x: 52, y: 8)
            }
            .rotationEffect(.degrees(sin(t * 1.6) * 6))
            .offset(y: sin(t * 2) * 4)
        }
    }
}

// MARK: - Card previews

/// Inset panel used inside cards for previews.
struct ClayInset<Content: View>: View {
    let label: String
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label).font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(1.4).opacity(0.65)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.white.opacity(0.42)))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(.white.opacity(0.5), lineWidth: 1.5))
    }
}

/// Looping "someone is typing" preview for the Speed test card.
struct TypingPreview: View {
    private let sentence = "the quick brown fox jumps over the lazy dog"
    var body: some View {
        ClayInset(label: "PREVIEW") {
            TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let count = sentence.count
                let step = Int(t * 9) % (count + 14)
                let typed = min(step, count)
                let caretOn = Int(t * 2.5) % 2 == 0 || step < count
                (Text(String(sentence.prefix(typed))).foregroundColor(Clay.ink)
                 + Text(caretOn ? "▎" : " ").foregroundColor(Clay.ink)
                 + Text(String(sentence.dropFirst(typed))).foregroundColor(Clay.ink.opacity(0.32)))
                    .font(.system(size: 15, weight: .semibold, design: .monospaced))
                    .lineSpacing(4)
                    .frame(maxWidth: .infinity, minHeight: 56, alignment: .topLeading)
            }
        }
    }
}

/// "Last played" and "up next" for the Games card. No games exist yet, so it is honest about that.
struct GamesPreview: View {
    @EnvironmentObject private var rewards: Rewards
    private let upNext: [(String, String)] = [("cloud.rain.fill", "Word Rain"), ("figure.run", "Key Runner"), ("scope", "Spear Duel")]
    var body: some View {
        ClayInset(label: "LAST PLAYED") {
            Text(rewards.lastGame.isEmpty ? "Nothing yet. Your first game lands here."
                                          : "\(rewards.lastGame) · \(rewards.lastScore) pts")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
            HStack(spacing: 6) {
                ForEach(upNext.prefix(2), id: \.1) { item in
                    HStack(spacing: 4) {
                        Image(systemName: item.0).font(.system(size: 10, weight: .bold))
                        Text(item.1).font(.system(size: 11, weight: .bold, design: .rounded)).lineLimit(1).fixedSize()
                    }
                    .padding(.horizontal, 8).padding(.vertical, 5)
                    .background(Clay.ink.opacity(0.12), in: Capsule())
                }
                Text("+\(upNext.count - 2) more").font(.system(size: 11, weight: .bold, design: .rounded)).opacity(0.6).fixedSize()
            }
        }
    }
}

/// The meadow goat, big and facing left.
struct GoatFigure: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
            Canvas { context, size in
                ClayBackdrop.goat(&context, x: size.width * 0.56, base: size.height * 0.94, s: size.height / 78, facing: -1,
                                  t: timeline.date.timeIntervalSinceReferenceDate * 0.5, phase: 0)
            }
        }
        .accessibilityHidden(true)
    }
}
