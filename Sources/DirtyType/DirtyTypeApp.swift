import SwiftUI
import Carbon
import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        if let icon = AppResources.logo { NSApp.applicationIconImage = icon }
        NSApp.activate(ignoringOtherApps: true)
        DispatchQueue.main.async {
            NSApp.windows.first?.makeKeyAndOrderFront(nil)
        }
    }
}

@main
struct DirtyTypeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    var body: some Scene {
        WindowGroup { RootView().frame(minWidth: 880, minHeight: 720) }
            .defaultSize(width: 1040, height: 800)
    }
}

enum Palette {
    static let background = Color(red: 0.09, green: 0.10, blue: 0.11)
    static let panel = Color(red: 0.14, green: 0.15, blue: 0.16)
    static let accent = Color(red: 0.62, green: 0.92, blue: 0.48)
}

func keyboardLayout() -> String {
    guard let source = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue(),
          let pointer = TISGetInputSourceProperty(source, kTISPropertyLocalizedName) else { return "Unknown layout" }
    return Unmanaged<CFString>.fromOpaque(pointer).takeUnretainedValue() as String
}

struct RootView: View {
    @AppStorage("firstName") private var savedName = ""
    @State private var showSplash = true
    @AppStorage("introComplete") private var introComplete = false
    @AppStorage("purpose") private var purpose = ""
    @AppStorage("experience") private var experience = ""
    @AppStorage("dailyMinutes") private var dailyMinutes = 10
    @AppStorage("hardest") private var hardest = ""
    @AppStorage("goalWPM") private var goalWPM = 0
    @StateObject private var progress = LearnProgress()
    @StateObject private var rewards = Rewards()
    @State private var route: Route = .home
    @State private var layout = keyboardLayout()

    enum Route { case home, practice, learn, lesson(Lesson), profile, games, rain, runner, jar, duel }

    /// Full wipe: back to the welcome flow with no saved data.
    private func eraseAll() {
        progress.reset(); rewards.reset()
        savedName = ""; goalWPM = 0; purpose = ""; experience = ""; hardest = ""; dailyMinutes = 10
        route = .home
        introComplete = false
    }

    private func go(_ next: Route) {
        SoundFX.shared.play(.swish)
        withAnimation(.easeInOut(duration: 0.3)) { route = next }
    }

    private var mood: MusicBox.Mood {
        guard introComplete else { return .meadow }
        switch route {
        case .rain, .runner, .jar, .duel: return .arcade
        case .practice: return .focus
        case .lesson: return .quiet
        default: return .meadow
        }
    }

    var body: some View {
        ZStack {
            if !introComplete {
                OnboardingView { layout = keyboardLayout(); withAnimation(.easeOut(duration: 0.4)) { introComplete = true } }
                    .transition(.opacity)
            } else {
                switch route {
                case .home:
                    HomeView(name: savedName, goalWPM: goalWPM,
                             completed: progress.completed, total: progress.total, upcoming: Array(progress.upcomingTitles.prefix(2)),
                             onLearn: { go(.learn) },
                             onSpeed: { go(.practice) },
                             onGames: { go(.games) },
                             onProfile: { go(.profile) })
                        .transition(.opacity)
                case .profile:
                    ProfileView(layout: layout, onBack: { go(.home) }, onEraseAll: eraseAll)
                        .transition(.opacity)
                case .learn:
                    LearnView(name: savedName, onBack: { go(.home) }, onOpen: { go(.lesson($0)) })
                        .transition(.opacity)
                case .lesson(let lesson):
                    LessonView(lesson: lesson, onClose: { go(.learn) }, onOpen: { go(.lesson($0)) })
                        .id(lesson.id)
                        .transition(.opacity)
                case .games:
                    GamesMenuView(onBack: { go(.home) }, onRain: { go(.rain) }, onRunner: { go(.runner) }, onJar: { go(.jar) }, onDuel: { go(.duel) })
                        .transition(.opacity)
                case .rain:
                    WordRainView(onBack: { go(.games) })
                        .transition(.opacity)
                case .runner:
                    KeyRunnerView(onBack: { go(.games) })
                        .transition(.opacity)
                case .jar:
                    CandyJarView(onBack: { go(.games) })
                        .transition(.opacity)
                case .duel:
                    SpearDuelView(onBack: { go(.games) })
                        .transition(.opacity)
                case .practice:
                    SpeedTestView(name: savedName, goalWPM: goalWPM, onBack: { go(.home) })
                        .transition(.opacity)
                }
            }
        }
        .environmentObject(progress)
        .environmentObject(rewards)
        .overlay {
            if showSplash {
                SplashView(onDone: { withAnimation(.easeOut(duration: 0.5)) { showSplash = false } })
                    .transition(.opacity)
                    .zIndex(100)
            }
        }
        .onAppear { MusicBox.shared.set(mood) }
        .onChange(of: mood) { _, new in MusicBox.shared.set(new) }
        .overlay(alignment: .top) {
            if let sticker = rewards.justEarned {
                StickerToast(sticker: sticker).padding(.top, 24)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .foregroundStyle(.white)
        .tint(Palette.accent)
        .preferredColorScheme(.dark)
    }
}
