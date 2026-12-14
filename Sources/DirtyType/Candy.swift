import SwiftUI

/// A wrapped sweet with twisted ends. Candies replace stars as the lesson reward.
struct Candy: View {
    var color: Color = Clay.coral
    var size: CGFloat = 40
    var earned = true

    private var tint: Color { earned ? color : Clay.ink.opacity(0.14) }

    var body: some View {
        ZStack {
            // twisted wrapper ends
            ForEach([-1.0, 1.0], id: \.self) { side in
                CandyTwist()
                    .fill(LinearGradient(colors: [tint.tinted(0.25), tint.tinted(-0.1)], startPoint: .top, endPoint: .bottom))
                    .frame(width: size * 0.5, height: size * 0.62)
                    .scaleEffect(x: side)
                    .offset(x: side * size * 0.6)
            }
            // body
            Capsule()
                .fill(LinearGradient(colors: [tint.tinted(0.4), tint], startPoint: .top, endPoint: .bottom))
                .frame(width: size, height: size * 0.74)
                .overlay {
                    // candy stripes
                    ZStack {
                        ForEach(0..<3, id: \.self) { i in
                            Capsule().fill(.white.opacity(earned ? 0.4 : 0.15))
                                .frame(width: size * 0.1, height: size)
                                .rotationEffect(.degrees(28))
                                .offset(x: CGFloat(i - 1) * size * 0.3)
                        }
                    }
                    .clipShape(Capsule())
                }
                .overlay(Capsule().stroke(.white.opacity(earned ? 0.6 : 0.25), lineWidth: max(1, size * 0.04)))
                .overlay(alignment: .topLeading) {
                    Capsule().fill(.white.opacity(earned ? 0.6 : 0.2))
                        .frame(width: size * 0.26, height: size * 0.09)
                        .offset(x: size * 0.14, y: size * 0.1)
                }
        }
        .frame(width: size * 1.7, height: size)
        .shadow(color: earned ? tint.tinted(-0.5).opacity(0.9) : .clear, radius: 0, y: size * 0.07)
    }
}

/// The fan-shaped twist at each end of the wrapper.
struct CandyTwist: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.maxY), control: CGPoint(x: rect.maxX - rect.width * 0.3, y: rect.midY))
        path.closeSubpath()
        return path
    }
}

enum CandyPalette {
    static let colors: [Color] = [Clay.coral, Clay.lilac, Clay.sky]
}
