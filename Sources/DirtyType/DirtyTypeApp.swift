import SwiftUI

@main
struct DirtyTypeApp: App {
    var body: some Scene {
        WindowGroup {
            TypingView()
                .frame(minWidth: 640, minHeight: 440)
        }
        .defaultSize(width: 840, height: 560)
    }
}

struct TypingView: View {
    private let prompt = "Make room for the words that matter. Take your time and find your rhythm."
    @State private var input = ""
    @FocusState private var isTyping: Bool

    private var complete: Bool { input == prompt }
    private var correctCount: Int {
        zip(input, prompt).filter { $0 == $1 }.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("Dirty Type")
                .font(.largeTitle.bold())
            Text("Find your rhythm.")
                .foregroundStyle(.secondary)
            Text(prompt)
                .font(.title2.monospaced())
                .textSelection(.enabled)
            TextEditor(text: $input)
                .font(.title3.monospaced())
                .focused($isTyping)
                .padding(8)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(.secondary.opacity(0.3)))
                .accessibilityLabel("Type the passage")
            HStack {
                Text(complete ? "Passage complete" : "\(correctCount) / \(prompt.count) correct characters")
                    .foregroundStyle(complete ? Color.green : Color.secondary)
                    .accessibilityLabel(complete ? "Passage complete" : "\(correctCount) of \(prompt.count) characters correct in position")
                Spacer()
                Button("Restart") {
                    input = ""
                    isTyping = true
                }
                .keyboardShortcut("r", modifiers: .command)
            }
        }
        .padding(40)
        .onAppear { isTyping = true }
    }
}
