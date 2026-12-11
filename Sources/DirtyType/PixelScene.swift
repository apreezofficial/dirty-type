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
            (Int(Double(rows) * 0.24), 1.6, 1, 0), (Int(Double(rows) * 0.38), 1.0, 2, 40), (Int(Double(rows) * 0.30), 0.7, 1, 90)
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

        // Fireflies
        for i in 0..<10 {
            let x = Int((rnd(i + 300) * Double(cols) + sin(t * 0.6 + Double(i)) * 4))
            let y = horizon + 4 + Int(rnd(i + 400) * 14 + cos(t * 0.8 + Double(i)) * 2)
            if sin(t * 1.5 + Double(i) * 2) > 0 { rect(&c, x, y, 1, 1, Color(red: 1, green: 0.95, blue: 0.5)) }
        }
    }
}

extension View {
    /// Hard 1-step shadow that keeps bare text readable over the scene.
    func pixelShadow() -> some View { shadow(color: .black.opacity(0.4), radius: 0, x: 0, y: 3) }
}

extension Font {
    /// Title face: Iowan Old Style Black (ships with macOS); falls back to the system serif.
    static func display(_ size: CGFloat) -> Font { .custom("IowanOldStyle-Black", size: size) }
}
