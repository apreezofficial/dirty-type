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
    @State private var goalDraft = 40
    @State private var name = ""
    @FocusState private var nameFocused: Bool
    @State private var step = 0
    @State private var layout = keyboardLayout()
    @State private var baseline: TypingResult?

    enum Route { case home, practice, learn, lesson(Lesson), profile, games, rain, runner, jar, duel }

    /// Full wipe: back to the welcome flow with no saved data.
    private func eraseAll() {
        progress.reset(); rewards.reset()
        savedName = ""; name = ""; goalWPM = 0; purpose = ""; experience = ""; hardest = ""; dailyMinutes = 10
        baseline = nil; step = 0; route = .home
        introComplete = false
    }

    private func go(_ next: Route) {
        SoundFX.shared.play(.swish)
        withAnimation(.easeInOut(duration: 0.3)) { route = next }
    }

    private var mood: MusicBox.Mood {
        guard introComplete else { return .meadow }
        switch route {
        case .rain, .runner: return .arcade
        case .practice: return .focus
        case .lesson: return .quiet
        default: return .meadow
        }
    }

    private func speakStep(_ step: Int) {
        let line: String
        switch step {
        case 0: line = "What's your name?"
        case 2: line = "Say hi! Type the sentence."
        case 3: line = "One more time. You've got this!"
        case 4: line = "Why are you here, \(savedName)?"
        case 5: line = "How do you type today?"
        case 6: line = "How long can you practice each day?"
        case 7: line = "What feels the trickiest?"
        case 8: line = "Pick your speed goal."
        default: line = "Yay, \(savedName)! You're in! Let's have fun!"
        }
        Speaker.shared.say(line)
    }

    var body: some View {
        ZStack {
            if !introComplete {
                PixelScene()
                VStack(alignment: .leading, spacing: 28) {
                    HStack {
                        LogoMark(width: 64)
                        Spacer()
                    }
                    .pixelShadow()
                    onboardingStage
                }
                .padding(40)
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
        .onAppear { MusicBox.shared.set(mood); if !introComplete { speakStep(step) } }
        .onChange(of: mood) { _, new in MusicBox.shared.set(new) }
        .onChange(of: step) { _, new in
            SoundFX.shared.play(new == 9 ? .win : .swish)
            speakStep(new)
        }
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

    // MARK: Onboarding — bare text on the scene, each step slides up into the next.

    private var onboardingStage: some View {
        ZStack {
            onboarding
                .id(step)
                .transition(.asymmetric(
                    insertion: .move(edge: .bottom).combined(with: .opacity),
                    removal: .move(edge: .top).combined(with: .opacity)))
        }
        .animation(.spring(response: 0.7, dampingFraction: 0.85), value: step)
        .padding(.bottom, 130)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
    }

    private func headline(_ text: String, size: CGFloat = 64) -> some View {
        Text(text).font(.display(size)).tracking(-1.5)
            .multilineTextAlignment(.center).pixelShadow()
    }

    private func whisper(_ text: String) -> some View {
        Text(text).font(.system(size: 18, design: .monospaced)).foregroundStyle(.white.opacity(0.85))
            .multilineTextAlignment(.center).pixelShadow()
    }

    @ViewBuilder private var onboarding: some View {
        switch step {
        case 0:
            VStack(spacing: 30) {
                headline("What’s your name?")
                TextField("", text: $name)
                    .textFieldStyle(.plain).multilineTextAlignment(.center)
                    .font(.display(40))
                    .frame(maxWidth: 420).padding(.bottom, 8)
                    .overlay(alignment: .bottom) { Rectangle().fill(.white.opacity(0.7)).frame(height: 3) }
                    .focused($nameFocused)
                    .onAppear { nameFocused = true }
                    .onSubmit { advanceName() }
                whisper(cleanName.isEmpty ? "type it, then press return" : "press return ↵")
            }
        case 2:
            VStack(spacing: 34) {
                WoollyMascot(size: 118, talking: true)
                headline("Say hi.")
                TypingSession(prompt: "Hello, my name is \(savedName).", layout: layout, bare: true, ignoreCase: true) { _ in
                    Task { try? await Task.sleep(for: .seconds(0.7)); step = 3 }
                }
            }
        case 3:
            VStack(spacing: 34) {
                WoollyMascot(size: 118, talking: true)
                headline("One more time. You’ve got this!")
                TypingSession(prompt: "I am finding my rhythm, one word at a time.", layout: layout, bare: true, ignoreCase: true) { result in
                    baseline = result
                    Task { try? await Task.sleep(for: .seconds(0.7)); step = 4 }
                }
            }
        case 4:
            question("Why are you here, \(savedName)?", Answers.purposes, icons: ["⚡️", "🎮", "🖐", "🎒", "🌟"]) { purpose = $0; step = 5 }
        case 5:
            question("How do you type today?", Answers.experiences, icons: ["🐣", "🙂", "😎", "🚀"]) { experience = $0; step = 6 }
        case 6:
            question("How long can you practice each day?",
                     Answers.minutes.map { "\($0) minutes" }, icons: ["⏱", "🕙", "🕑", "🔥"]) { answer in
                dailyMinutes = Int(answer.prefix(while: \.isNumber)) ?? 10; step = 7 }
        case 7:
            question("What feels the trickiest?", Answers.hardest, icons: ["🎯", "🐢", "🦶", "🔢"]) { answer in
                hardest = answer
                goalDraft = Self.goalTiers(base: baseline?.wpm ?? 30)[1].wpm
                step = 8 }
        case 8:
            let base = baseline?.wpm ?? 0
            let tiers = Self.goalTiers(base: baseline?.wpm ?? 30)
            VStack(spacing: 28) {
                headline("Pick your speed goal.", size: 52)
                whisper("You warmed up at \(base) WPM. How fast do you want to get?")
                HStack(spacing: 22) {
                    ForEach(Array(tiers.enumerated()), id: \.offset) { index, tier in
                        GoalTile(index: index + 1, title: tier.title, note: tier.note, wpm: tier.wpm,
                                 selected: goalDraft == tier.wpm) { goalDraft = tier.wpm }
                    }
                }
                HStack(spacing: 18) {
                    Text(tiers.contains { $0.wpm == goalDraft } ? "or fine-tune" : "custom target")
                        .font(.system(size: 15, design: .monospaced)).foregroundStyle(.white.opacity(0.85)).pixelShadow()
                    stepper("−", size: 36) { goalDraft = max(10, goalDraft - 1) }
                    Text("\(goalDraft) WPM").font(.system(size: 20, weight: .bold, design: .monospaced))
                        .frame(minWidth: 110).pixelShadow()
                    stepper("+", size: 36) { goalDraft = min(200, goalDraft + 1) }
                }
                pill("Lock in \(goalDraft) WPM  →") { goalWPM = goalDraft; step = 9 }
            }
        default:
            VStack(spacing: 26) {
                WoollyMascot(size: 150)
                headline("Yay, \(savedName)! You’re in.")
                if let result = baseline {
                    Text("\(result.wpm) WPM  ·  \(result.accuracy)% accuracy")
                        .font(.system(size: 26, weight: .semibold, design: .monospaced)).pixelShadow()
                }
                whisper("Goal: \(goalWPM) WPM  ·  \(dailyMinutes) minutes a day")
                pill("Enter  →") { introComplete = true }
            }
            .overlay { CandyRain(count: 34, duration: 4.5).allowsHitTesting(false) }
        }
    }

    private func question(_ title: String, _ options: [String], icons: [String] = [], pick: @escaping (String) -> Void) -> some View {
        VStack(spacing: 14) {
            WoollyMascot(size: 118)
            headline(title, size: 46)
            ChoiceList(options: options, icons: icons, onPick: pick)
        }
    }

    private func pill(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: { SoundFX.shared.play(.pop); action() }) {
            Text(title).font(.system(size: 20, weight: .bold, design: .monospaced))
                .padding(.horizontal, 28).padding(.vertical, 12)
                .background(.white, in: Capsule()).foregroundStyle(Color(red: 0.08, green: 0.28, blue: 0.16))
        }
        .buttonStyle(.plain)
        .keyboardShortcut(.defaultAction)
    }

    static func goalTiers(base: Int) -> [(title: String, note: String, wpm: Int)] {
        func r5(_ x: Double) -> Int { Int((x / 5).rounded()) * 5 }
        let steady = min(190, max(base + 5, r5(Double(base) * 1.15)))
        let ambitious = min(195, max(steady + 5, r5(Double(base) * 1.35)))
        let fast = min(200, max(ambitious + 5, r5(Double(base) * 1.7)))
        return [("Cozy", "an easy win", steady), ("Brave", "a big push", ambitious), ("Rocket", "super speedy", fast)]
    }

    private func stepper(_ symbol: String, size: CGFloat = 56, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(symbol).font(.system(size: size * 0.6, weight: .bold, design: .monospaced))
                .frame(width: size, height: size)
                .overlay(Rectangle().stroke(.white, lineWidth: 3))
                .pixelShadow()
        }
        .buttonStyle(.plain)
    }

    private var cleanName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private func advanceName() {
        guard !cleanName.isEmpty else { return }
        savedName = String(cleanName.prefix(40)); layout = keyboardLayout(); step = 2
    }
}

extension View {
    @ViewBuilder func pixelShadowIf(_ on: Bool) -> some View { if on { pixelShadow() } else { self } }
}

/// Bare option list: number keys 1–9 pick an answer, hover highlights.
struct ChoiceList: View {
    let options: [String]
    var icons: [String] = []
    let onPick: (String) -> Void
    @State private var hovered: Int?
    @State private var picked: Int?
    @State private var shown = false
    private let colors: [Color] = [Clay.coral, Clay.sun, Clay.lime, Clay.sky, Clay.lilac]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(options.enumerated()), id: \.offset) { index, option in
                let color = colors[index % colors.count]
                let on = hovered == index || picked == index
                Button {
                    SoundFX.shared.play(.pop)
                    picked = index
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) { onPick(option) }
                } label: {
                    HStack(spacing: 14) {
                        Text(index < icons.count ? icons[index] : "\(index + 1)")
                            .font(.system(size: 24)).frame(width: 40)
                        Text(option)
                            .font(.custom("IowanOldStyle-Bold", size: 24))
                            .foregroundStyle(Clay.ink)
                        Spacer(minLength: 0)
                        Text("\(index + 1)")
                            .font(.system(size: 14, weight: .heavy, design: .rounded))
                            .foregroundStyle(Clay.ink.opacity(0.45))
                    }
                    .padding(.horizontal, 20).padding(.vertical, 12)
                    .frame(width: 560)
                    .background(
                        Capsule().fill(LinearGradient(colors: [color.tinted(0.35), color], startPoint: .top, endPoint: .bottom))
                            .shadow(color: color.tinted(-0.4), radius: 0, y: 5)
                    )
                    .overlay(Capsule().stroke(.white.opacity(on ? 0.9 : 0.45), lineWidth: on ? 3 : 1.5))
                    .scaleEffect(picked == index ? 1.06 : (on ? 1.02 : 1))
                    .overlay { if picked == index { CandyBurst(count: 13, radius: 150, life: 0.9).allowsHitTesting(false) } }
                    .opacity(shown ? 1 : 0)
                    .offset(x: shown ? 0 : 60)
                    .animation(.spring(response: 0.42, dampingFraction: 0.7).delay(Double(index) * 0.07), value: shown)
                    .animation(.spring(response: 0.25, dampingFraction: 0.6), value: on)
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .onHover { inside in hovered = inside ? index : (hovered == index ? nil : hovered) }
                .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: [])
            }
        }
        .onAppear { shown = true }
    }
}

/// Big selectable goal option. Selected = solid white with a check; unselected = outlined.
struct GoalTile: View {
    let index: Int
    let title: String
    let note: String
    let wpm: Int
    let selected: Bool
    let action: () -> Void
    @State private var hovered = false
    private let ink = Color(red: 0.08, green: 0.28, blue: 0.16)
    var body: some View {
        Button(action: { SoundFX.shared.play(.click); action() }) {
            VStack(spacing: 6) {
                Text(selected ? "✓ SELECTED" : title.uppercased())
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                Text("\(wpm)").font(.display(64)).monospacedDigit()
                Text("WPM").font(.system(size: 15, weight: .bold, design: .monospaced))
                Text(note).font(.system(size: 14, design: .monospaced)).opacity(0.85)
            }
            .foregroundStyle(selected ? ink : .white)
            .frame(width: 190).padding(.vertical, 20)
            .background {
                Rectangle().fill(selected ? Color.white : Color.black.opacity(hovered ? 0.34 : 0.2))
                    .shadow(color: .black.opacity(0.35), radius: 0, x: 0, y: selected ? 7 : 4)
            }
            .overlay(Rectangle().stroke(.white, lineWidth: selected ? 4 : 3))
            .offset(y: selected || hovered ? -4 : 0)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: selected)
            .animation(.easeOut(duration: 0.12), value: hovered)
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .keyboardShortcut(KeyEquivalent(Character("\(index)")), modifiers: [])
        .accessibilityLabel("\(title): \(wpm) words per minute")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
