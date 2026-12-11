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
    static let accent = Color(red: 0.94, green: 0.65, blue: 0.34)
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
    @State private var baseline: TypingResult?
    @State private var mode = "Flow"
    private let modes = ["Flow", "Home row", "Reach"]
    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            HStack {
                Image(systemName: "keyboard.fill").foregroundStyle(Palette.accent)
                Text("dirty type").font(.title3.bold())
                Spacer()
                Text(introComplete ? "YOUR DAILY MOMENT OF FOCUS" : "A LITTLE INTRO. A NEW RHYTHM.")
                    .font(.caption.monospaced()).foregroundStyle(.secondary)
            }
            Divider()
            if introComplete {
                HStack {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Find your flow, \(savedName).").font(.largeTitle.bold())
                        Text("Relax your shoulders. Let accuracy lead the way.").foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Profile") { name = savedName; step = 0; introComplete = false }
                }
                Picker("Practice", selection: $mode) { ForEach(modes, id: \.self) { Text($0) } }
                    .pickerStyle(.segmented)
                TypingSession(prompt: practicePrompt, layout: layout) { _ in }.id(mode)
            } else {
                HStack(spacing: 8) {
                    ForEach(0..<4) { index in
                        Capsule().fill(index <= step ? Palette.accent : Palette.panel).frame(height: 4)
                    }
                }
                onboarding
            }
            Spacer(minLength: 0)
            HStack {
                Text("LESS RUSH. MORE RHYTHM.")
                Spacer()
                Text("Made for your next small improvement.")
            }.font(.caption.monospaced()).foregroundStyle(.secondary)
        }
        .padding(40)
        .background(Palette.background)
        .foregroundStyle(.white)
        .tint(Palette.accent)
        .preferredColorScheme(.dark)
    }
    private var practicePrompt: String {
        switch mode {
        case "Home row": return "asdf jkl; asdf jkl; sad lad fall ask flask salad"
        case "Reach": return "quiet rivers flow past open windows while bright ideas take shape"
        default: return "small steps make a steady rhythm. give each word a little room and let your hands find their way."
        }
    }
    @ViewBuilder private var onboarding: some View {
        switch step {
        case 0:
            Text("First, what should we call you?").font(.largeTitle.bold())
            Text("Your first name is all we need. It stays on this Mac.").foregroundStyle(.secondary)
            TextField("First name", text: $name).textFieldStyle(.roundedBorder).font(.title2).frame(maxWidth: 380)
                .focused($nameFocused)
                .onAppear { nameFocused = true }
                .onSubmit { advanceName() }
            Button("Let’s meet →") { advanceName() }.buttonStyle(.borderedProminent)
                .disabled(cleanName.isEmpty)
        case 1:
            Text("Make yourself at home, \(savedName).").font(.largeTitle.bold())
            Text("We detected your active Mac input source.").foregroundStyle(.secondary)
            Label(layout, systemImage: "keyboard").font(.title2).padding(24).background(Palette.panel, in: RoundedRectangle(cornerRadius: 16))
            Text("Using a different layout? Switch it in the macOS input menu, then refresh. Physical keyboard model detection isn’t available here.")
                .foregroundStyle(.secondary).frame(maxWidth: 600, alignment: .leading)
            HStack {
                Button("Refresh detection") { layout = keyboardLayout() }
                Button("Looks good →") { step = 2 }.buttonStyle(.borderedProminent)
            }
        case 2:
            Text("Your first few words.").font(.largeTitle.bold())
            Text("Type the welcome below, including your name. The clock starts with your first character. This is a warm-up, not a grade.").foregroundStyle(.secondary)
            TypingSession(prompt: "Hello, my name is \(savedName). I am finding my rhythm, one word at a time.", layout: layout) { result in
                baseline = result
                step = 3
            }
        default:
            Image(systemName: "checkmark.seal.fill").font(.system(size: 48)).foregroundStyle(Palette.accent)
            Text("Intro complete. You’re in, \(savedName).").font(.largeTitle.bold())
            Text("A small beginning worth building on.").foregroundStyle(.secondary)
            if let result = baseline {
                ResultStrip(result: result)
                Text("Your warm-up baseline is just a starting point. Aim for comfortable, accurate typing before chasing speed.").foregroundStyle(.secondary)
            }
            Button("Enter the typing room →") { introComplete = true }.buttonStyle(.borderedProminent)
        }
    }
    private var cleanName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private func advanceName() {
        guard !cleanName.isEmpty else { return }
        savedName = String(cleanName.prefix(40)); step = 1
    }
}
