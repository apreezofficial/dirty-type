import SwiftUI

/// A shower of candies that tumbles down the screen. Used for big wins.
struct CandyRain: View {
    var count = 26
    var duration: Double = 4.2

    private struct Piece: Identifiable {
        let id: Int
        let x: CGFloat, delay: Double, speed: CGFloat, size: CGFloat
        let spin: Double, sway: CGFloat, phase: Double, color: Color
    }

    @State private var start = Date()
    private let pieces: [Piece]

    init(count: Int = 26, duration: Double = 4.2) {
        self.count = count
        self.duration = duration
        let palette: [Color] = [Clay.coral, Clay.lilac, Clay.sky, Clay.sun, Clay.lime, Clay.mint]
        pieces = (0..<count).map { i in
            Piece(id: i, x: .random(in: 0.04...0.96), delay: .random(in: 0...1.3), speed: .random(in: 0.38...0.7),
                  size: .random(in: 16...32), spin: .random(in: -240...240), sway: .random(in: 8...26),
                  phase: .random(in: 0...6), color: palette[i % palette.count])
        }
    }

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                let t = timeline.date.timeIntervalSince(start)
                ZStack {
                    if t < duration {
                        ForEach(pieces) { p in
                            let age = t - p.delay
                            let y = CGFloat(age) * p.speed * geo.size.height - 40
                            if age > 0 && y < geo.size.height + 50 {
                                Candy(color: p.color, size: p.size)
                                    .rotationEffect(.degrees(p.spin * age))
                                    .position(x: p.x * geo.size.width + sin(age * 2.2 + p.phase) * p.sway, y: y)
                            }
                        }
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .onAppear { start = Date() }
    }
}

/// A quick pop of small candies from one spot, like confetti.
struct CandyBurst: View {
    var count = 11
    var radius: CGFloat = 120
    var life: Double = 1.0

    private struct Bit: Identifiable {
        let id: Int
        let angle: Double, speed: CGFloat, size: CGFloat, spin: Double, color: Color
    }

    @State private var start = Date()
    private let bits: [Bit]

    init(count: Int = 11, radius: CGFloat = 120, life: Double = 1.0) {
        self.count = count; self.radius = radius; self.life = life
        let palette: [Color] = [Clay.coral, Clay.lilac, Clay.sky, Clay.sun, Clay.lime]
        bits = (0..<count).map { i in
            Bit(id: i, angle: Double(i) / Double(count) * 2 * .pi + .random(in: -0.25...0.25), speed: .random(in: 0.65...1.0),
                size: .random(in: 9...15), spin: .random(in: -480...480), color: palette[i % palette.count])
        }
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSince(start)
            ZStack {
                if t < life {
                    ForEach(bits) { b in
                        let p = CGFloat(min(1, t / life))
                        let out = radius * b.speed * (1 - pow(1 - p, 2))
                        Candy(color: b.color, size: b.size)
                            .rotationEffect(.degrees(b.spin * t))
                            .offset(x: cos(b.angle) * out, y: sin(b.angle) * out + 40 * p * p)
                            .opacity(1 - Double(p) * Double(p))
                            .scaleEffect(1 - 0.3 * p)
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .onAppear { start = Date() }
    }
}

/// A candy that gently wobbles, used next to counters.
struct WobblyCandy: View {
    var color: Color = Clay.coral
    var size: CGFloat = 18
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Candy(color: color, size: size)
                .rotationEffect(.degrees(sin(t * 2.4) * 9))
                .scaleEffect(1 + 0.06 * sin(t * 3.1))
                .offset(y: sin(t * 1.9) * 1.5)
        }
    }
}
