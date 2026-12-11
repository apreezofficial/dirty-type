import SwiftUI

/// Original animated pixel-art meadow: drifting clouds, swaying trees, twinkling flowers.
struct PixelScene: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 15.0)) { timeline in
            Canvas { context, size in
                Self.draw(&context, size: size, time: timeline.date.timeIntervalSinceReferenceDate)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private static let unit: CGFloat = 8

    private static func rnd(_ i: Int) -> Double {
        let x = sin(Double(i) * 12.9898) * 43758.5453
        return x - floor(x)
    }

    private static func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }

    private static func rect(_ c: inout GraphicsContext, _ x: Int, _ y: Int, _ w: Int, _ h: Int, _ color: Color) {
        c.fill(Path(CGRect(x: CGFloat(x) * unit, y: CGFloat(y) * unit,
                           width: CGFloat(w) * unit, height: CGFloat(h) * unit)), with: .color(color))
    }

    private static func disc(_ c: inout GraphicsContext, cx: Int, cy: Int, r: Int, _ color: Color) {
        for dy in -r...r {
            for dx in -r...r where dx * dx + dy * dy <= r * r + r / 2 {
                rect(&c, cx + dx, cy + dy, 1, 1, color)
            }
        }
    }

    private static func draw(_ c: inout GraphicsContext, size: CGSize, time t: Double) {
        let cols = Int(size.width / unit) + 2
        let rows = Int(size.height / unit) + 2
        let horizon = Int(Double(rows) * 0.62)

        // Sky in stepped bands
        let bandHeight = 4
        for r in stride(from: 0, to: horizon + 6, by: bandHeight) {
            let k = Double(r) / Double(horizon)
            rect(&c, 0, r, cols, bandHeight,
                 Color(red: lerp(0.08, 0.50, k), green: lerp(0.33, 0.76, k), blue: lerp(0.76, 0.96, k)))
        }

        // Clouds
        let clouds: [(y: Int, speed: Double, scale: Int, offset: Double)] = [
            (Int(Double(rows) * 0.21), 1.6, 1, 0), (Int(Double(rows) * 0.29), 1.0, 1, 40), (Int(Double(rows) * 0.24), 0.7, 1, 90)
        ]
        let blobs: [(Int, Int, Int)] = [(0, 0, 3), (4, -2, 4), (9, 0, 3), (5, 1, 3), (13, 1, 2)]
        for cloud in clouds {
            let span = Double(cols + 50)
            let x = Int((t * cloud.speed + cloud.offset).truncatingRemainder(dividingBy: span)) - 25
            for b in blobs {
                disc(&c, cx: x + b.0 * cloud.scale, cy: cloud.y + b.1 * cloud.scale + 1, r: b.2 * cloud.scale,
                     Color(red: 0.72, green: 0.85, blue: 0.98))
            }
            for b in blobs {
                disc(&c, cx: x + b.0 * cloud.scale, cy: cloud.y + b.1 * cloud.scale, r: b.2 * cloud.scale, .white)
            }
        }

        // Far hills
        for x in 0..<cols {
            let h = horizon - Int(sin(Double(x) * 0.05) * 3 + sin(Double(x) * 0.13) * 2 + 4)
            rect(&c, x, h, 1, rows - h, Color(red: 0.36, green: 0.62, blue: 0.52))
        }
        // Mid hills
        for x in 0..<cols {
            let h = horizon + 2 - Int(sin(Double(x) * 0.08 + 2) * 3 + sin(Double(x) * 0.21) * 1.5)
            rect(&c, x, h, 1, rows - h, Color(red: 0.27, green: 0.56, blue: 0.30))
        }
        // Meadow
        let meadow = horizon + 8
        for x in 0..<cols {
            let h = meadow - Int(sin(Double(x) * 0.06 + 1) * 2)
            rect(&c, x, h, 1, rows - h, Color(red: 0.22, green: 0.50, blue: 0.22))
            if (x + h) % 3 == 0 { rect(&c, x, h, 1, 1, Color(red: 0.34, green: 0.64, blue: 0.28)) }
        }
        // Lower grass band
        let low = Int(Double(rows) * 0.88)
        for x in 0..<cols {
            let h = low + Int(sin(Double(x) * 0.17) * 1.2)
            rect(&c, x, h, 1, rows - h, Color(red: 0.13, green: 0.36, blue: 0.17))
            if x % 2 == 0 { rect(&c, x, h - 1, 1, 1, Color(red: 0.13, green: 0.36, blue: 0.17)) }
        }

        // Trees
        let trees: [(Double, Int)] = [(0.06, 11), (0.93, 14), (0.82, 9)]
        for (index, tree) in trees.enumerated() {
            let baseX = Int(Double(cols) * tree.0)
            let baseY = meadow + 6
            let height = tree.1
            let sway = Int((sin(t * 1.1 + Double(index) * 1.7) * 1.4).rounded())
            rect(&c, baseX - 1, baseY - height, 3, height, Color(red: 0.42, green: 0.28, blue: 0.16))
            rect(&c, baseX + 1, baseY - height, 1, height, Color(red: 0.32, green: 0.21, blue: 0.12))
            let top = baseY - height
            disc(&c, cx: baseX + sway, cy: top - 2, r: 7, Color(red: 0.10, green: 0.34, blue: 0.20))
            disc(&c, cx: baseX - 5 + sway, cy: top + 1, r: 5, Color(red: 0.10, green: 0.34, blue: 0.20))
            disc(&c, cx: baseX + 5 + sway, cy: top + 1, r: 5, Color(red: 0.10, green: 0.34, blue: 0.20))
            disc(&c, cx: baseX - 2 + sway, cy: top - 4, r: 4, Color(red: 0.20, green: 0.50, blue: 0.26))
            disc(&c, cx: baseX + 3 + sway, cy: top - 3, r: 2, Color(red: 0.30, green: 0.62, blue: 0.30))
        }

        // Flowers that twinkle
        let colors: [Color] = [.red, .yellow, .white, Color(red: 1, green: 0.6, blue: 0.8)]
        for i in 0..<46 {
            let x = Int(rnd(i) * Double(cols))
            let y = meadow + 3 + Int(rnd(i + 100) * Double(rows - meadow - 4))
            guard y < rows else { continue }
            let pulse = sin(t * 2 + Double(i)) > 0.6
            rect(&c, x, y, 1, 1, colors[i % colors.count])
            if pulse {
                rect(&c, x - 1, y, 1, 1, .white.opacity(0.9))
                rect(&c, x + 1, y, 1, 1, .white.opacity(0.9))
                rect(&c, x, y - 1, 1, 1, .white.opacity(0.9))
            }
        }

        // Spear throwers: two teams across the field
        let rightX = [0.70, 0.78, 0.87]
        let leftX = [0.13, 0.21, 0.29]
        for i in 0..<3 {
            let depth = [0, 4, 2][i]
            thrower(&c, id: i, x0: Int(Double(cols) * leftX[i]), gy: meadow + 12 + depth, f: 1, t: t, cols: cols)
            thrower(&c, id: i + 3, x0: Int(Double(cols) * rightX[i]), gy: meadow + 12 + depth, f: -1, t: t, cols: cols)
        }

        // Fireflies
        for i in 0..<10 {
            let x = Int((rnd(i + 300) * Double(cols) + sin(t * 0.6 + Double(i)) * 4))
            let y = horizon + 4 + Int(rnd(i + 400) * 14 + cos(t * 0.8 + Double(i)) * 2)
            if sin(t * 1.5 + Double(i) * 2) > 0 { rect(&c, x, y, 1, 1, Color(red: 1, green: 0.95, blue: 0.5)) }
        }
    }

    // MARK: Spear throwers

    private static let tunics: [Color] = [
        Color(red: 0.88, green: 0.25, blue: 0.27), Color(red: 0.22, green: 0.56, blue: 0.90),
        Color(red: 0.97, green: 0.78, blue: 0.25), Color(red: 0.62, green: 0.36, blue: 0.85),
        Color(red: 0.20, green: 0.74, blue: 0.55), Color(red: 0.96, green: 0.48, blue: 0.20)]
    private static let skins: [Color] = [
        Color(red: 0.96, green: 0.79, blue: 0.64), Color(red: 0.78, green: 0.55, blue: 0.38),
        Color(red: 0.55, green: 0.36, blue: 0.24), Color(red: 0.99, green: 0.85, blue: 0.72),
        Color(red: 0.42, green: 0.27, blue: 0.18), Color(red: 0.88, green: 0.67, blue: 0.50)]
    private static let hairs: [Color] = [
        Color(red: 0.12, green: 0.10, blue: 0.10), Color(red: 0.36, green: 0.20, blue: 0.10),
        Color(red: 0.92, green: 0.78, blue: 0.30), Color(red: 0.72, green: 0.20, blue: 0.15),
        Color(red: 0.12, green: 0.10, blue: 0.10), Color(red: 0.85, green: 0.85, blue: 0.88)]

    private static func plot(_ c: inout GraphicsContext, _ x: Double, _ y: Double, _ color: Color) {
        rect(&c, Int(x.rounded()), Int(y.rounded()), 1, 1, color)
    }

    private static func line(_ c: inout GraphicsContext, _ a: (Double, Double), _ b: (Double, Double), _ color: Color) {
        let n = Int(max(abs(b.0 - a.0), abs(b.1 - a.1)).rounded())
        guard n > 0 else { plot(&c, a.0, a.1, color); return }
        for i in 0...n {
            let k = Double(i) / Double(n)
            plot(&c, a.0 + (b.0 - a.0) * k, a.1 + (b.1 - a.1) * k, color)
        }
    }

    private static func norm(_ v: (Double, Double)) -> (Double, Double) {
        let l = max((v.0 * v.0 + v.1 * v.1).squareRoot(), 0.0001)
        return (v.0 / l, v.1 / l)
    }

    private static func mix(_ a: (Double, Double), _ b: (Double, Double), _ k: Double) -> (Double, Double) {
        (a.0 + (b.0 - a.0) * k, a.1 + (b.1 - a.1) * k)
    }

    private static func spear(_ c: inout GraphicsContext, tail: (Double, Double), dir: (Double, Double), length: Int = 13, visible: Int? = nil) {
        let shaft = Color(red: 0.95, green: 0.82, blue: 0.50)
        let head = Color(red: 0.93, green: 0.95, blue: 1.0)
        let tassel = Color(red: 0.95, green: 0.25, blue: 0.25)
        // Sample at half-pixel steps so diagonal spears stay solid.
        for half in 0..<((visible ?? length) * 2) {
            let i = Double(half) / 2
            let p = (tail.0 + dir.0 * i, tail.1 + dir.1 * i)
            plot(&c, p.0, p.1, i >= Double(length - 2) ? head : (Int(i) == length - 4 ? tassel : shaft))
        }
    }

    private static func thrower(_ c: inout GraphicsContext, id: Int, x0: Int, gy: Int, f: Double, t: Double, cols: Int) {
        let period = 5.5
        let cycle = t / period + Double(id) * 0.37
        let k = Int(floor(cycle))
        let ph = cycle - floor(cycle)
        let x = Double(x0), g = Double(gy)

        func landing(_ k: Int) -> (Double, Double) {
            let d = Double(cols) * 0.30 + rnd(k * 7 + id * 13) * Double(cols) * 0.12
            return (x + f * d, g)
        }
        func stuck(_ e: (Double, Double)) {
            let dir = norm((f * 0.45, 1))
            spear(&c, tail: (e.0 - dir.0 * 9, e.1 - dir.1 * 9), dir: dir, length: 13, visible: 9)
        }
        if ph < 0.3 { stuck(landing(k - 1)) }
        if ph >= 0.9 { stuck(landing(k)) }

        let tunic = tunics[id % tunics.count], skin = skins[(id * 5 + 1) % skins.count], hair = hairs[(id * 3) % hairs.count]
        let ix = x0, iy = gy

        // Legs, boots, torso, head
        rect(&c, ix - 1, iy - 4, 1, 4, Color(red: 0.16, green: 0.18, blue: 0.30))
        rect(&c, ix, iy - 4, 1, 4, Color(red: 0.16, green: 0.18, blue: 0.30))
        rect(&c, ix - 1, iy - 1, 1, 1, Color(red: 0.10, green: 0.10, blue: 0.12))
        rect(&c, ix, iy - 1, 1, 1, Color(red: 0.10, green: 0.10, blue: 0.12))
        rect(&c, ix - 2, iy - 9, 4, 5, tunic)
        rect(&c, ix - 2, iy - 6, 4, 1, Color(red: 0.12, green: 0.12, blue: 0.14)) // belt
        rect(&c, ix - 1, iy - 12, 3, 3, skin)
        rect(&c, ix - 1, iy - 13, 3, 1, hair)
        rect(&c, f > 0 ? ix - 1 : ix + 1, iy - 12, 1, 2, hair) // hair on the back of the head
        rect(&c, ix + (f > 0 ? 1 : -1) , iy - 11, 1, 1, Color(red: 0.08, green: 0.08, blue: 0.10)) // eye

        // Throwing arm + held spear
        let idleHand = (x + f * 2, g - 6), idleDir = norm((f * 0.15, -1))
        let backHand = (x - f * 2, g - 10), backDir = norm((f * 1, -0.5))
        let frontHand = (x + f * 3, g - 9), frontDir = norm((f * 1, -0.25))
        let restHand = (x + f * 1, g - 5)
        var hand = idleHand, dir = idleDir, holding = true
        if ph < 0.3 { }
        else if ph < 0.42 {
            let w = (ph - 0.3) / 0.12; let e = w * w * (3 - 2 * w)
            hand = mix(idleHand, backHand, e); dir = norm(mix(idleDir, backDir, e))
        } else if ph < 0.5 {
            let w = (ph - 0.42) / 0.08
            hand = mix(backHand, frontHand, w); dir = norm(mix(backDir, frontDir, w))
        } else {
            holding = false
            hand = mix(frontHand, restHand, min(1, (ph - 0.5) / 0.2))
        }
        line(&c, (x, g - 8), hand, skin)
        if holding { spear(&c, tail: (hand.0 - dir.0 * 4, hand.1 - dir.1 * 4), dir: dir) }

        // Flight
        if ph >= 0.5 && ph < 0.9 {
            let p = (ph - 0.5) / 0.4
            let s = frontHand, e = landing(k)
            let arc = 13.0 + rnd(k * 3 + id) * 4
            let pos = (s.0 + (e.0 - s.0) * p, s.1 + (e.1 - s.1) * p - arc * 4 * p * (1 - p))
            let d = norm((e.0 - s.0, (e.1 - s.1) - arc * 4 * (1 - 2 * p)))
            spear(&c, tail: (pos.0 - d.0 * 6.5, pos.1 - d.1 * 6.5), dir: d)
        }
        // Landing dust
        if ph >= 0.9 {
            let q = (ph - 0.9) / 0.1, e = landing(k)
            for j in 0..<6 {
                let px = e.0 + (rnd(j + k * 5 + id) - 0.5) * 9 * q
                let py = e.1 - 1 - q * (2 + rnd(j + 40) * 4)
                plot(&c, px, py, Color(red: 0.90, green: 0.95, blue: 0.75).opacity(1 - q))
            }
        }
    }

}

extension View {
    /// Hard 1-step shadow that keeps bare text readable over the scene.
    func pixelShadow() -> some View {
        shadow(color: .black.opacity(0.4), radius: 0, x: 0, y: 3)
            .shadow(color: Color(red: 0.05, green: 0.15, blue: 0.35).opacity(0.55), radius: 7, x: 0, y: 0)
    }
}

extension Font {
    /// Title face: Iowan Old Style Black (ships with macOS); falls back to the system serif.
    static func display(_ size: CGFloat) -> Font { .custom("IowanOldStyle-Black", size: size) }
}
