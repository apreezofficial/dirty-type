import AppKit
import SwiftUI

/// "Paused" card with one way out: Resume.
struct PauseCard: View {
    let onResume: () -> Void
    var body: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
            VStack(spacing: 14) {
                WoollyMascot(size: 100)
                Text("Paused").font(.kid(44)).foregroundStyle(Clay.ink)
                Button(action: onResume) {
                    Text("Resume").font(.system(size: 20, weight: .bold, design: .rounded))
                        .padding(.horizontal, 40).padding(.vertical, 14)
                        .background(Clay.ink, in: Capsule()).foregroundStyle(Clay.lime)
                }
                .buttonStyle(ClayPress()).keyboardShortcut(.defaultAction)
            }
            .padding(34)
            .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Clay.cream).shadow(color: .black.opacity(0.25), radius: 20, y: 10))
        }
    }
}

/// Round pause button for a game header. Esc works too.
struct PauseButton: View {
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: "pause.fill").font(.system(size: 15, weight: .bold))
                .frame(width: 40, height: 40).background(.white.opacity(0.92), in: Circle()).foregroundStyle(Clay.ink)
        }
        .buttonStyle(ClayPress()).keyboardShortcut(.cancelAction).accessibilityLabel("Pause")
    }
}

extension View {
    /// Runs `action` when the child leaves the app or minimises the window.
    func onLeaveApp(_ action: @escaping () -> Void) -> some View {
        onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in action() }
            .onReceive(NotificationCenter.default.publisher(for: NSWindow.didMiniaturizeNotification)) { _ in action() }
    }
}

/// How quick a game should be for this child, from the speed they picked. Never zero.
enum GamePace {
    static var wpm: Double { wpm(goal: UserDefaults.standard.integer(forKey: "goalWPM")) }
    static func wpm(goal: Int) -> Double { min(60, max(8, Double(goal > 0 ? goal : 20) * 0.8)) }
}
