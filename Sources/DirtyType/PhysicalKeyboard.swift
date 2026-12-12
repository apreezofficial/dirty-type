import AppKit
import SwiftUI

// MARK: - Tracks the real keyboard

/// Watches every physical key press so the on-screen board can press down with you,
/// whether you hit the right key, a wrong one, or a modifier.
@MainActor
final class KeyTracker: ObservableObject {
    enum Kind { case neutral, right, wrong }

    @Published private(set) var down: [UInt16: Kind] = [:]
    /// What the child should type next, so each press can be marked right or wrong.
    var expectedCharacter: Character?

    private var monitor: Any?
    private var downAt: [UInt16: Date] = [:]
    private let modifierCodes: Set<UInt16> = [54, 55, 56, 57, 58, 59, 60, 61, 63]
    private let minimumVisible: TimeInterval = 0.14

    func start() {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp, .flagsChanged]) { [weak self] event in
            MainActor.assumeIsolated { self?.handle(event) }
            return event
        }
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        down = [:]
        downAt = [:]
    }

    private func handle(_ event: NSEvent) {
        let code = event.keyCode
        switch event.type {
        case .keyDown:
            guard !event.isARepeat else { return }
            press(code, kind: kind(for: event))
        case .keyUp:
            release(code)
        case .flagsChanged:
            guard modifierCodes.contains(code) else { return }
            if down[code] == nil { press(code, kind: .neutral) } else { release(code) }
        default:
            break
        }
    }

    private func kind(for event: NSEvent) -> Kind {
        // Backspace, arrows, escape and so on never count as a mistake.
        guard let typed = event.characters?.lowercased(), typed.count == 1,
              let scalar = typed.unicodeScalars.first, scalar.value >= 32, scalar.value < 63000 else { return .neutral }
        guard let expected = expectedCharacter else { return .wrong }
        return typed == String(expected).lowercased() ? .right : .wrong
    }

    /// Used by the mouse too, so clicking the on-screen keys animates them as well.
    func press(_ code: UInt16, kind: Kind) {
        downAt[code] = Date()
        withAnimation(.spring(response: 0.12, dampingFraction: 0.6)) { down[code] = kind }
    }

    func release(_ code: UInt16) {
        let held = Date().timeIntervalSince(downAt[code] ?? .distantPast)
        let delay = max(0, minimumVisible - held)
        Task { @MainActor in
            if delay > 0 { try? await Task.sleep(for: .seconds(delay)) }
            withAnimation(.spring(response: 0.2, dampingFraction: 0.7)) { _ = self.down.removeValue(forKey: code) }
        }
    }
}

// MARK: - Board layout

private struct KeySpec: Identifiable {
    let code: UInt16
    let main: String
    var shifted: String? = nil
    var width: CGFloat = 1
    var symbol: String? = nil
    var id: UInt16 { code }
}

private enum Board {
    static func letters(_ pairs: [(UInt16, String)]) -> [KeySpec] { pairs.map { KeySpec(code: $0.0, main: $0.1) } }

    static let functionRow: [KeySpec] =
        [KeySpec(code: 53, main: "esc", width: 1.5)] +
        [(122, "F1"), (120, "F2"), (99, "F3"), (118, "F4"), (96, "F5"), (97, "F6"),
         (98, "F7"), (100, "F8"), (101, "F9"), (109, "F10"), (103, "F11"), (111, "F12")]
            .map { KeySpec(code: $0.0, main: $0.1, width: 1.125) }

    static let numberRow: [KeySpec] =
        [(50, "`", "~"), (18, "1", "!"), (19, "2", "@"), (20, "3", "#"), (21, "4", "$"), (23, "5", "%"), (22, "6", "^"),
         (26, "7", "&"), (28, "8", "*"), (25, "9", "("), (29, "0", ")"), (27, "-", "_"), (24, "=", "+")]
            .map { KeySpec(code: $0.0, main: $0.1, shifted: $0.2) } + [KeySpec(code: 51, main: "delete", width: 2, symbol: "delete.left")]

    static let topRow: [KeySpec] =
        [KeySpec(code: 48, main: "tab", width: 1.5)] +
        letters([(12, "q"), (13, "w"), (14, "e"), (15, "r"), (17, "t"), (16, "y"), (32, "u"), (34, "i"), (31, "o"), (35, "p")]) +
        [KeySpec(code: 33, main: "[", shifted: "{"), KeySpec(code: 30, main: "]", shifted: "}"),
         KeySpec(code: 42, main: "\\", shifted: "|", width: 1.5)]

    static let homeRow: [KeySpec] =
        [KeySpec(code: 57, main: "caps", width: 1.75)] +
        letters([(0, "a"), (1, "s"), (2, "d"), (3, "f"), (5, "g"), (4, "h"), (38, "j"), (40, "k"), (37, "l")]) +
        [KeySpec(code: 41, main: ";", shifted: ":"), KeySpec(code: 39, main: "'", shifted: "\""),
         KeySpec(code: 36, main: "return", width: 2.25, symbol: "return")]

    static let bottomRow: [KeySpec] =
        [KeySpec(code: 56, main: "shift", width: 2.25, symbol: "shift")] +
        letters([(6, "z"), (7, "x"), (8, "c"), (9, "v"), (11, "b"), (45, "n"), (46, "m")]) +
        [KeySpec(code: 43, main: ",", shifted: "<"), KeySpec(code: 47, main: ".", shifted: ">"), KeySpec(code: 44, main: "/", shifted: "?"),
         KeySpec(code: 60, main: "shift", width: 2.75, symbol: "shift")]

    static let spaceRow: [KeySpec] = [
        KeySpec(code: 63, main: "fn"), KeySpec(code: 59, main: "ctrl", symbol: "control"), KeySpec(code: 58, main: "opt", symbol: "option"),
        KeySpec(code: 55, main: "cmd", width: 1.25, symbol: "command"), KeySpec(code: 49, main: "", width: 5.5),
        KeySpec(code: 54, main: "cmd", width: 1.25, symbol: "command"), KeySpec(code: 61, main: "opt", symbol: "option"),
    ]

    static let all: [KeySpec] = functionRow + numberRow + topRow + homeRow + bottomRow + spaceRow +
        [KeySpec(code: 123, main: ""), KeySpec(code: 126, main: ""), KeySpec(code: 125, main: ""), KeySpec(code: 124, main: "")]

    /// macOS key code for the key that types this character.
    static func code(for character: Character) -> UInt16? {
        if character == " " { return 49 }
        let lower = String(character).lowercased()
        return all.first { $0.main == lower || $0.shifted == String(character) }?.code
    }
}

// MARK: - The keyboard

/// A chunky, Keychron-style board in our clay colours. Keys press down for any key you hit.
struct PhysicalKeyboard: View {
    let next: Character?
    @ObservedObject var tracker: KeyTracker
    var candy = false

    private let gap: CGFloat = 5
    private let pad: CGFloat = 14

    private var nextCodes: Set<UInt16> {
        guard let next else { return [] }
        var codes: Set<UInt16> = []
        if let info = Keymap.info(next) {
            if let code = Board.code(for: info.key) { codes.insert(code) }
            if info.shift, let finger = Keymap.fingerOf[info.key] { codes.insert(finger.isLeft ? 60 : 56) }
        } else if let code = Board.code(for: next) {
            codes.insert(code)
        }
        return codes
    }

    var body: some View {
        GeometryReader { geo in
            let u = max(20, min((geo.size.width - pad * 2 - gap * 14) / 15, (geo.size.height - pad * 2 - gap * 5) / 5.62))
            VStack(spacing: gap) {
                row(Board.functionRow, u: u, height: u * 0.62)
                row(Board.numberRow, u: u, height: u)
                row(Board.topRow, u: u, height: u)
                row(Board.homeRow, u: u, height: u)
                row(Board.bottomRow, u: u, height: u)
                HStack(spacing: gap) {
                    ForEach(Board.spaceRow) { spec in keyView(spec, width: width(spec, u), height: u, u: u) }
                    arrows(u: u)
                }
            }
            .padding(pad)
            .background {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(LinearGradient(colors: [Clay.ink.tinted(0.12), Clay.ink], startPoint: .top, endPoint: .bottom))
                    .shadow(color: .black.opacity(0.3), radius: 0, y: 7)
            }
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(.white.opacity(0.18), lineWidth: 2))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(2.55, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private func width(_ spec: KeySpec, _ u: CGFloat) -> CGFloat { spec.width * u + (spec.width - 1) * gap }

    private func row(_ keys: [KeySpec], u: CGFloat, height: CGFloat) -> some View {
        HStack(spacing: gap) {
            ForEach(keys) { spec in keyView(spec, width: width(spec, u), height: height, u: u) }
        }
    }

    private func arrows(u: CGFloat) -> some View {
        let half = (u - gap) / 2
        return HStack(spacing: gap) {
            keyView(KeySpec(code: 123, main: "", symbol: "arrowtriangle.left.fill"), width: u, height: u, u: u)
            VStack(spacing: gap) {
                keyView(KeySpec(code: 126, main: "", symbol: "arrowtriangle.up.fill"), width: u, height: half, u: u)
                keyView(KeySpec(code: 125, main: "", symbol: "arrowtriangle.down.fill"), width: u, height: half, u: u)
            }
            keyView(KeySpec(code: 124, main: "", symbol: "arrowtriangle.right.fill"), width: u, height: u, u: u)
        }
    }

    // MARK: One key

    private func fingerColor(_ spec: KeySpec) -> Color? {
        guard candy, spec.main.count == 1, let key = spec.main.first else { return nil }
        return Keymap.fingerOf[key]?.color
    }

    private func keyView(_ spec: KeySpec, width: CGFloat, height: CGFloat, u: CGFloat) -> some View {
        let state = tracker.down[spec.code]
        let pressed = state != nil
        let isNext = nextCodes.contains(spec.code)
        let cream = Color(red: 0.98, green: 0.96, blue: 0.90)

        let face: Color = switch state {
        case .right: Clay.lime
        case .wrong: Color(red: 1.0, green: 0.42, blue: 0.40)
        case .neutral: Clay.sun.tinted(0.35)
        case nil: fingerColor(spec)?.tinted(0.3) ?? cream
        }
        let side = face.tinted(-0.32)
        let lift: CGFloat = pressed ? 2 : 6
        let radius = u * 0.18

        return ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: radius, style: .continuous).fill(side)
            RoundedRectangle(cornerRadius: radius, style: .continuous).fill(face)
                .frame(height: max(8, height - lift))
                .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).stroke(.white.opacity(0.5), lineWidth: 1.2))
                .overlay { label(spec, u: u) }
                .offset(y: pressed ? lift * 0.6 : 0)
        }
        .frame(width: width, height: height)
        .overlay {
            if isNext && !pressed {
                RoundedRectangle(cornerRadius: radius, style: .continuous).stroke(Clay.sky, lineWidth: 3)
                    .shadow(color: Clay.sky, radius: 7)
            }
        }
        .scaleEffect(pressed ? 0.97 : 1)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in if tracker.down[spec.code] == nil { tracker.press(spec.code, kind: .neutral) } }
                .onEnded { _ in tracker.release(spec.code) }
        )
    }

    @ViewBuilder private func label(_ spec: KeySpec, u: CGFloat) -> some View {
        let ink = Clay.ink
        if let symbol = spec.symbol, spec.main.isEmpty || spec.main.count > 1 {
            VStack(spacing: 1) {
                Image(systemName: symbol).font(.system(size: u * 0.26, weight: .bold))
                if spec.width > 1.4 && !spec.main.isEmpty {
                    Text(spec.main).font(.system(size: u * 0.2, weight: .bold, design: .rounded))
                }
            }
            .foregroundStyle(ink.opacity(0.85))
        } else if spec.main.count > 1 {
            Text(spec.main).font(.system(size: u * 0.24, weight: .bold, design: .rounded)).foregroundStyle(ink.opacity(0.85))
        } else if let shifted = spec.shifted {
            VStack(spacing: 0) {
                Text(shifted).font(.system(size: u * 0.22, weight: .semibold, design: .rounded)).opacity(0.55)
                Text(spec.main).font(.system(size: u * 0.3, weight: .bold, design: .rounded))
            }
            .foregroundStyle(ink)
        } else {
            Text(spec.main.uppercased()).font(.system(size: u * 0.34, weight: .bold, design: .rounded)).foregroundStyle(ink)
        }
    }
}
