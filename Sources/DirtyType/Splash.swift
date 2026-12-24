import AppKit
import SwiftUI

/// The launch splash: the logo, the app name and a "powered by Ap" credit in a typewriter face.
/// It fades after a moment, or sooner when clicked.
struct SplashView: View {
    let onDone: () -> Void
    @State private var appear = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.47, green: 0.80, blue: 0.95), Color(red: 0.75, green: 0.92, blue: 0.97), Color(red: 0.91, green: 0.97, blue: 0.99)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 18) {
                LogoMark(width: 120)
                    .scaleEffect(appear ? 1 : 0.6)
                    .rotationEffect(.degrees(appear ? -4 : 12))
                    .shadow(color: .black.opacity(0.2), radius: 14, y: 8)
                Text("Dirty Type")
                    .font(.display(48)).tracking(-1)
                    .foregroundStyle(Color(red: 0.06, green: 0.20, blue: 0.14))
                    .opacity(appear ? 1 : 0)
                Spacer().frame(height: 56)
                HStack(spacing: 6) {
                    Text("powered by")
                        .foregroundStyle(Color(red: 0.06, green: 0.20, blue: 0.14).opacity(0.8))
                    Button {
                        if let url = URL(string: "https://apcodesphere.xyz") { NSWorkspace.shared.open(url) }
                    } label: {
                        Text("Ap")
                            .underline(true, pattern: .dot)
                            .foregroundStyle(Color(red: 0.06, green: 0.20, blue: 0.14))
                    }
                    .buttonStyle(.plain)
                    .help("Open apcodesphere.xyz")
                }
                .font(.custom("Courier New", size: 17).weight(.bold))
                .opacity(appear ? 1 : 0)
            }
            .padding(40)
        }
        .contentShape(Rectangle())
        .onTapGesture { onDone() }
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.62)) { appear = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) { onDone() }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Dirty Type, powered by Ap")
    }
}
