import SwiftUI

struct TypingResult {
    let wpm: Int
    let accuracy: Int
    let seconds: Int
}

struct ResultStrip: View {
    let result: TypingResult
    var body: some View {
        HStack(spacing: 48) {
            metric("WPM", result.wpm)
            metric("ACCURACY %", result.accuracy)
            metric("SECONDS", result.seconds)
        }.padding(24).frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.panel, in: RoundedRectangle(cornerRadius: 16))
    }
    private func metric(_ title: String, _ value: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(value)").font(.largeTitle.monospacedDigit()).foregroundStyle(Palette.accent)
            Text(title).font(.caption.monospaced()).foregroundStyle(.secondary)
        }
    }
}

struct TypingSession: View {
    let prompt: String
    let layout: String
    var bare = false
    var ignoreCase = false
    let onComplete: (TypingResult) -> Void
    @State private var input = ""
    @State private var started: Date?
    @State private var result: TypingResult?
    @State private var attempts = 0
    @State private var errors = 0
    @FocusState private var focused: Bool
    private func same(_ a: Character, _ b: Character) -> Bool {
        ignoreCase ? a.lowercased() == b.lowercased() : a == b
    }
    private var nextCharacter: String {
        input.count < prompt.count ? String(Array(prompt)[input.count]).lowercased() : ""
    }
    var body: some View {
        if bare { bareBody } else { panelBody }
    }
    private var bareBody: some View {
        VStack(alignment: .leading, spacing: 30) {
            Text(attributedPrompt).font(.system(size: 30, weight: .semibold, design: .monospaced))
                .lineSpacing(12).frame(maxWidth: .infinity, alignment: .leading)
                .shadow(color: .black.opacity(0.4), radius: 0, x: 0, y: 3)
                .accessibilityLabel("Passage: \(prompt)")
            TextField("start typing…", text: $input)
                .textFieldStyle(.plain).font(.system(size: 22, design: .monospaced))
                .padding(.bottom, 10)
                .overlay(alignment: .bottom) { Rectangle().fill(.white.opacity(0.6)).frame(height: 3) }
                .focused($focused).disabled(result != nil)
                .onChange(of: input) { old, new in record(old: old, new: new) }
                .accessibilityLabel("Type the passage exactly")
        }
        .frame(maxWidth: 820)
        .onAppear { focused = true }
    }
    private var panelBody: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(attributedPrompt).font(.system(size: 25, weight: .medium, design: .monospaced))
                .lineSpacing(9).frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityLabel("Passage: \(prompt)")
            TextField("Start typing here…", text: $input)
                .textFieldStyle(.plain).font(.title3.monospaced()).padding(16)
                .background(Palette.background, in: RoundedRectangle(cornerRadius: 10))
                .focused($focused).disabled(result != nil)
                .onChange(of: input) { old, new in record(old: old, new: new) }
                .accessibilityLabel("Type the passage exactly")
            HStack {
                Text(result == nil ? "Match the passage · backspace to correct" : "Passage complete")
                Spacer()
                Button("Restart ↺") { reset() }.keyboardShortcut("r", modifiers: .command)
            }.font(.caption).foregroundStyle(.secondary)
            if let result { ResultStrip(result: result) }
            keyboard
        }.padding(28).background(Palette.panel, in: RoundedRectangle(cornerRadius: 20))
        .onAppear { focused = true }
    }
    private var attributedPrompt: AttributedString {
        var output = AttributedString()
        let typed = Array(input)
        for (index, character) in prompt.enumerated() {
            var part = AttributedString(String(character))
            if bare {
                part.foregroundColor = index < typed.count ? (same(typed[index], character) ? .white : Color(red: 1, green: 0.42, blue: 0.42)) : .white.opacity(0.55)
                if index == typed.count { part.backgroundColor = .white.opacity(0.3) }
            } else {
                part.foregroundColor = index < typed.count ? (same(typed[index], character) ? .white : .red) : .gray
                if index == typed.count { part.backgroundColor = Palette.accent.opacity(0.3) }
            }
            output.append(part)
        }
        return output
    }
    private var keyboard: some View {
        VStack(spacing: 7) {
            Text(layout).font(.caption).foregroundStyle(.secondary)
            if layout.lowercased().contains("u.s.") || layout.lowercased().contains("abc") || layout.lowercased().contains("british") {
                ForEach(["qwertyuiop", "asdfghjkl;", "zxcvbnm,./"], id: \.self) { row in
                    HStack(spacing: 6) {
                        ForEach(Array(row.enumerated()), id: \.offset) { _, key in
                            Text(String(key)).font(.body.monospaced()).frame(width: 40, height: 38)
                                .background(nextCharacter == String(key) ? Palette.accent : Palette.background, in: RoundedRectangle(cornerRadius: 7))
                                .foregroundStyle(nextCharacter == String(key) ? .black : .gray)
                        }
                    }
                }
                Text("space").font(.caption.monospaced()).frame(width: 230, height: 30)
                    .background(nextCharacter == " " ? Palette.accent : Palette.background, in: RoundedRectangle(cornerRadius: 6))
                    .foregroundStyle(nextCharacter == " " ? .black : .gray)
            } else {
                Text("Follow your physical keyboard. The key guide is available for US / ABC / British layouts.").font(.caption).foregroundStyle(.secondary)
            }
        }.frame(maxWidth: .infinity).accessibilityElement(children: .ignore)
            .accessibilityLabel("Next character: \(nextCharacter == " " ? "space" : nextCharacter)")
    }
    private func record(old: String, new: String) {
        guard result == nil else { return }
        if started == nil && !new.isEmpty { started = Date() }
        let before = Array(old), after = Array(new), target = Array(prompt)
        let prefix = zip(before, after).prefix(while: { $0 == $1 }).count
        if after.count > prefix {
            var slipped = false
            for index in prefix..<after.count {
                attempts += 1
                if index >= target.count || !same(after[index], target[index]) { errors += 1; slipped = true }
            }
            SoundFX.shared.play(slipped ? .wrong : (after.last == " " ? .space : (after.count % 2 == 0 ? .key : .keyAlt)))
        }
        guard (ignoreCase ? new.lowercased() == prompt.lowercased() : new == prompt), let started else { return }
        let elapsed = max(Date().timeIntervalSince(started), 0.1)
        let finished = TypingResult(wpm: Int((Double(prompt.count) / 5) / (elapsed / 60)),
                                    accuracy: attempts == 0 ? 100 : Int(Double(attempts - errors) / Double(attempts) * 100),
                                    seconds: Int(elapsed.rounded(.up)))
        result = finished
        onComplete(finished)
    }
    private func reset() {
        input = ""; started = nil; result = nil; attempts = 0; errors = 0; focused = true
    }
}
