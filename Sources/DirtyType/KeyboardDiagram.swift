import SwiftUI

// MARK: - Fingers and key map (QWERTY)

enum Finger: CaseIterable {
    case lp, lr, lm, li, lt, rt, ri, rm, rr, rp

    var isLeft: Bool { [.lp, .lr, .lm, .li, .lt].contains(self) }

    var label: String {
        switch self {
        case .lp: "Left pinky"
        case .lr: "Left ring"
        case .lm: "Left middle"
        case .li: "Left index"
        case .lt, .rt: "Thumb"
        case .ri: "Right index"
        case .rm: "Right middle"
        case .rr: "Right ring"
        case .rp: "Right pinky"
        }
    }

    var color: Color {
        switch self {
        case .lp, .rp: Clay.coral
        case .lr, .rr: Clay.tangerine
        case .lm, .rm: Clay.sun
        case .li, .ri: Clay.sky
        case .lt, .rt: Clay.lime
        }
    }
}

enum Keymap {
    static let rows = ["`1234567890-=", "qwertyuiop[]\\", "asdfghjkl;'", "zxcvbnm,./"]

    static let fingerOf: [Character: Finger] = {
        let groups: [(Finger, String)] = [
            (.lp, "`1qaz"), (.lr, "2wsx"), (.lm, "3edc"), (.li, "4rfv5tgb"),
            (.ri, "6yhn7ujm"), (.rm, "8ik,"), (.rr, "9ol."), (.rp, "0p;/-[]'=\\"), (.lt, " ")]
        var map: [Character: Finger] = [:]
        for (finger, keys) in groups { for key in keys { map[key] = finger } }
        return map
    }()

    static let shifted: [Character: Character] = [
        "~": "`", "!": "1", "@": "2", "#": "3", "$": "4", "%": "5", "^": "6", "&": "7", "*": "8",
        "(": "9", ")": "0", "_": "-", "+": "=", "{": "[", "}": "]", "|": "\\", ":": ";", "\"": "'",
        "<": ",", ">": ".", "?": "/"]

    /// The physical key for a typed character, and whether Shift is needed.
    static func info(_ ch: Character) -> (key: Character, shift: Bool)? {
        if ch.isUppercase, let lower = ch.lowercased().first { return (lower, true) }
        if let base = shifted[ch] { return (base, true) }
        return fingerOf[ch] != nil ? (ch, false) : nil
    }

    /// Fingers needed to type this character (including the opposite pinky for Shift).
    static func fingers(for ch: Character) -> Set<Finger> {
        guard let info = info(ch), let finger = fingerOf[info.key] else { return [] }
        var set: Set<Finger> = [finger]
        if info.shift { set.insert(finger.isLeft ? .rp : .lp) }
        return set
    }
}

// MARK: - Keyboard diagram

struct KeyboardDiagram: View {
    /// The next character to type (highlighted with a pop), if any.
    var active: Character?
    /// Keys to emphasise in explainer slides. Everything else dims when non-empty.
    var highlight: Set<Character> = []

    var body: some View {
        GeometryReader { geo in
            let unit = geo.size.width / 13.7
            let activeInfo = active.flatMap { Keymap.info($0) }
            VStack(spacing: unit * 0.12) {
                ForEach(Array(Keymap.rows.enumerated()), id: \.offset) { index, row in
                    HStack(spacing: unit * 0.12) {
                        if index == 3 {
                            shiftKey(unit: unit, side: .left, on: activeInfo.map { $0.shift && !(Keymap.fingerOf[$0.key]?.isLeft ?? true) } ?? false)
                        }
                        ForEach(Array(row), id: \.self) { key in keyView(key, unit: unit, activeKey: activeInfo?.key) }
                        if index == 3 {
                            shiftKey(unit: unit, side: .right, on: activeInfo.map { $0.shift && (Keymap.fingerOf[$0.key]?.isLeft ?? false) } ?? false)
                        }
                    }
                    .padding(.leading, unit * [0, 0.5, 0.75, 0][index])
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                HStack {
                    spaceBar(unit: unit, on: activeInfo?.key == " ")
                }
                .frame(maxWidth: .infinity)
            }
        }
        .aspectRatio(13.7 / 5.0, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private func keyView(_ key: Character, unit: CGFloat, activeKey: Character?) -> some View {
        let finger = Keymap.fingerOf[key] ?? .li
        let isActive = activeKey == key
        let dimmed = !highlight.isEmpty && !highlight.contains(key) && !isActive
        let emphasised = highlight.contains(key)
        return ZStack {
            RoundedRectangle(cornerRadius: unit * 0.2, style: .continuous)
                .fill(finger.color.tinted(-0.3)).offset(y: unit * 0.07)
            RoundedRectangle(cornerRadius: unit * 0.2, style: .continuous)
                .fill(LinearGradient(colors: [finger.color.tinted(0.3), finger.color], startPoint: .topLeading, endPoint: .bottomTrailing))
            if isActive || emphasised {
                RoundedRectangle(cornerRadius: unit * 0.2, style: .continuous).stroke(.white, lineWidth: 3)
            }
            Text(String(key).uppercased()).font(.system(size: unit * 0.38, weight: .bold, design: .rounded)).foregroundStyle(Clay.ink)
            if key == "f" || key == "j" {
                Capsule().fill(Clay.ink.opacity(0.55)).frame(width: unit * 0.28, height: unit * 0.05).offset(y: unit * 0.28)
            }
        }
        .frame(width: unit * 0.88, height: unit * 0.88)
        .scaleEffect(isActive ? 1.2 : (emphasised ? 1.1 : 1))
        .opacity(dimmed ? 0.28 : 1)
        .zIndex(isActive ? 1 : 0)
        .shadow(color: isActive ? .white.opacity(0.9) : .clear, radius: 8)
        .animation(.spring(response: 0.25, dampingFraction: 0.6), value: isActive)
    }

    private enum Side { case left, right }

    private func shiftKey(unit: CGFloat, side: Side, on: Bool) -> some View {
        let color = Finger.lp.color
        return ZStack {
            RoundedRectangle(cornerRadius: unit * 0.2, style: .continuous).fill(color.tinted(-0.3)).offset(y: unit * 0.07)
            RoundedRectangle(cornerRadius: unit * 0.2, style: .continuous)
                .fill(LinearGradient(colors: [color.tinted(0.3), color], startPoint: .topLeading, endPoint: .bottomTrailing))
            if on { RoundedRectangle(cornerRadius: unit * 0.2, style: .continuous).stroke(.white, lineWidth: 3) }
            Text("shift").font(.system(size: unit * 0.28, weight: .bold, design: .rounded)).foregroundStyle(Clay.ink)
        }
        .frame(width: unit * 1.45, height: unit * 0.88)
        .scaleEffect(on ? 1.1 : 1)
        .opacity(!highlight.isEmpty && !on ? 0.28 : 1)
        .animation(.spring(response: 0.25, dampingFraction: 0.6), value: on)
    }

    private func spaceBar(unit: CGFloat, on: Bool) -> some View {
        let color = Finger.lt.color
        let emphasised = highlight.contains(" ")
        return ZStack {
            RoundedRectangle(cornerRadius: unit * 0.2, style: .continuous).fill(color.tinted(-0.3)).offset(y: unit * 0.07)
            RoundedRectangle(cornerRadius: unit * 0.2, style: .continuous)
                .fill(LinearGradient(colors: [color.tinted(0.3), color], startPoint: .topLeading, endPoint: .bottomTrailing))
            if on || emphasised { RoundedRectangle(cornerRadius: unit * 0.2, style: .continuous).stroke(.white, lineWidth: 3) }
            Text("space").font(.system(size: unit * 0.28, weight: .bold, design: .rounded)).foregroundStyle(Clay.ink)
        }
        .frame(width: unit * 6.4, height: unit * 0.88)
        .scaleEffect(on ? 1.06 : 1)
        .opacity(!highlight.isEmpty && !(on || emphasised) ? 0.28 : 1)
        .animation(.spring(response: 0.25, dampingFraction: 0.6), value: on)
    }
}

// MARK: - Hands

/// Two stylised clay hands. Fingers in `active` lift and glow.
struct HandsView: View {
    var active: Set<Finger>

    var body: some View {
        HStack(spacing: 46) {
            hand([.lp, .lr, .lm, .li, .lt])
            hand([.rt, .ri, .rm, .rr, .rp])
        }
        .accessibilityHidden(true)
    }

    private func height(_ f: Finger) -> CGFloat {
        switch f {
        case .lp, .rp: 46
        case .lr, .rr: 60
        case .lm, .rm: 68
        case .li, .ri: 62
        case .lt, .rt: 38
        }
    }

    private func hand(_ fingers: [Finger]) -> some View {
        ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 1, green: 0.88, blue: 0.78), Color(red: 0.96, green: 0.76, blue: 0.64)], startPoint: .top, endPoint: .bottom))
                .frame(width: 142, height: 46).offset(y: 14)
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(fingers, id: \.self) { finger in
                    let on = active.contains(finger)
                    Capsule()
                        .fill(LinearGradient(colors: [finger.color.tinted(on ? 0.4 : 0.1), finger.color], startPoint: .top, endPoint: .bottom))
                        .overlay(Capsule().stroke(.white, lineWidth: on ? 3 : 0))
                        .frame(width: 22, height: height(finger) + (on ? 12 : 0))
                        .shadow(color: on ? .white.opacity(0.8) : .black.opacity(0.12), radius: on ? 8 : 2, y: on ? 0 : 3)
                        .animation(.spring(response: 0.25, dampingFraction: 0.55), value: on)
                }
            }
        }
        .frame(width: 142, height: 106, alignment: .bottom)
    }
}
