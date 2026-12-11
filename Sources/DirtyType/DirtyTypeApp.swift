import SwiftUI
import Carbon
import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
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
    @AppStorage("introComplete") private var introComplete = false
    @State private var name = ""
    @FocusState private var nameFocused: Bool
    @State private var step = 0
    @State private var layout = keyboardLayout()
    @State private var keyboardFound = false
    @State private var baseline: TypingResult?
    @State private var mode = "Flow"
    private let modes = ["Flow", "Home row", "Reach"]

    var body: some View {
        ZStack {
            if introComplete { Palette.background.ignoresSafeArea() } else { PixelScene() }
            VStack(alignment: .leading, spacing: 28) {
                HStack {
                    Image(systemName: "keyboard.fill").foregroundStyle(Palette.accent)
                    Text("dirty type").font(.system(.title2, design: .serif).bold())
                    Spacer()
                    if introComplete {
                        Text("YOUR DAILY MOMENT OF FOCUS").font(.caption.monospaced()).foregroundStyle(.secondary)
                    }
                }
                .pixelShadowIf(!introComplete)
                if introComplete { practiceRoom } else { onboardingStage }
                if introComplete {
                    Spacer(minLength: 0)
                    HStack {
                        Text("LESS RUSH. MORE RHYTHM.")
                        Spacer()
                        Text("Made for your next small improvement.")
                    }.font(.caption.monospaced()).foregroundStyle(.secondary)
                }
            }
            .padding(40)
        }
        .foregroundStyle(.white)
        .tint(Palette.accent)
        .preferredColorScheme(.dark)
    }

    private var practiceRoom: some View {
        VStack(alignment: .leading, spacing: 28) {
            Divider()
            HStack {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Find your flow, \(savedName).").font(.largeTitle.bold())
                    Text("Relax your shoulders. Let accuracy lead the way.").foregroundStyle(.secondary)
                }
                Spacer()
                Button("Profile") { name = savedName; step = 0; keyboardFound = false; introComplete = false }
            }
            Picker("Practice", selection: $mode) { ForEach(modes, id: \.self) { Text($0) } }
                .pickerStyle(.segmented)
            TypingSession(prompt: practicePrompt, layout: layout) { _ in }.id(mode)
        }
    }

    private var practicePrompt: String {
        switch mode {
        case "Home row": return "asdf jkl; asdf jkl; sad lad fall ask flask salad"
        case "Reach": return "quiet rivers flow past open windows while bright ideas take shape"
        default: return "small steps make a steady rhythm. give each word a little room and let your hands find their way."
        }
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
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
    }

    private func headline(_ text: String) -> some View {
        Text(text).font(.system(size: 52, weight: .bold, design: .serif))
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
                    .font(.system(size: 34, weight: .semibold, design: .serif))
                    .frame(maxWidth: 420).padding(.bottom, 8)
                    .overlay(alignment: .bottom) { Rectangle().fill(.white.opacity(0.7)).frame(height: 3) }
                    .focused($nameFocused)
                    .onAppear { nameFocused = true }
                    .onSubmit { advanceName() }
                whisper(cleanName.isEmpty ? "type it, then press return" : "press return ↵")
            }
        case 1:
            VStack(spacing: 26) {
                headline(keyboardFound ? "Found it." : "Hi, \(savedName). Let me look at your keyboard…")
                if keyboardFound {
                    Text(layout).font(.system(size: 30, weight: .semibold, design: .monospaced)).pixelShadow()
                        .transition(.scale.combined(with: .opacity))
                } else {
                    DetectingDots()
                }
            }
            .animation(.spring(response: 0.5, dampingFraction: 0.8), value: keyboardFound)
            .task {
                keyboardFound = false
                try? await Task.sleep(for: .seconds(1.6))
                layout = keyboardLayout(); keyboardFound = true
                try? await Task.sleep(for: .seconds(1.6))
                step = 2
            }
        case 2:
            VStack(spacing: 34) {
                headline("Say hi.")
                TypingSession(prompt: "Hello, my name is \(savedName).", layout: layout, bare: true) { _ in
                    Task { try? await Task.sleep(for: .seconds(0.7)); step = 3 }
                }
            }
        case 3:
            VStack(spacing: 34) {
                headline("Once more, a little longer.")
                TypingSession(prompt: "I am finding my rhythm, one word at a time.", layout: layout, bare: true) { result in
                    baseline = result
                    Task { try? await Task.sleep(for: .seconds(0.7)); step = 4 }
                }
            }
        default:
            VStack(spacing: 26) {
                headline("You’re in, \(savedName).")
                if let result = baseline {
                    Text("\(result.wpm) WPM  ·  \(result.accuracy)% accuracy")
                        .font(.system(size: 26, weight: .semibold, design: .monospaced)).pixelShadow()
                }
                Button { introComplete = true } label: {
                    Text("Enter  →").font(.system(size: 20, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 28).padding(.vertical, 12)
                        .background(.white, in: Capsule()).foregroundStyle(Color(red: 0.08, green: 0.28, blue: 0.16))
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.defaultAction)
            }
        }
    }

    private var cleanName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private func advanceName() {
        guard !cleanName.isEmpty else { return }
        savedName = String(cleanName.prefix(40)); step = 1
    }
}

struct DetectingDots: View {
    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { timeline in
            let phase = Int(timeline.date.timeIntervalSinceReferenceDate * 4) % 4
            HStack(spacing: 10) {
                ForEach(0..<3) { i in
                    Rectangle().fill(.white).frame(width: 12, height: 12)
                        .opacity(i < phase ? 1 : 0.25).pixelShadow()
                }
            }
        }
    }
}

extension View {
    @ViewBuilder func pixelShadowIf(_ on: Bool) -> some View { if on { pixelShadow() } else { self } }
}
