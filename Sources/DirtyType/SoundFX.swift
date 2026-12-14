import AVFoundation
import SwiftUI

// MARK: - Synthesizer
// Every sound and every music loop is built from simple waves in code, so there are no audio files to ship.

enum Synth {
    enum Wave { case sine, triangle, square, noise }

    struct Note {
        var freq: Double
        var end: Double? = nil      // glide to this frequency
        var start = 0.0
        var length: Double
        var volume = 0.5
        var wave: Wave = .sine
        var sustain = false         // soft attack and release (pads) instead of a quick pluck
    }

    static let rate = 44100.0

    static func midi(_ note: Int) -> Double { 440 * pow(2, Double(note - 69) / 12) }

    static func render(_ notes: [Note], minLength: Double = 0) -> [Float] {
        let total = max(minLength, notes.map { $0.start + $0.length }.max() ?? 0.1)
        var buffer = [Float](repeating: 0, count: Int(total * rate) + 1)
        var seed: UInt32 = 12345
        for note in notes {
            let begin = Int(note.start * rate)
            let count = Int(note.length * rate)
            var phase = 0.0
            for i in 0..<count where begin + i < buffer.count {
                let progress = Double(i) / Double(max(count, 1))
                let freq = note.freq + ((note.end ?? note.freq) - note.freq) * progress
                phase += freq / rate
                let cycle = phase - floor(phase)
                var sample: Double
                switch note.wave {
                case .sine: sample = sin(2 * .pi * phase)
                case .triangle: sample = 4 * abs(cycle - 0.5) - 1
                case .square: sample = cycle < 0.5 ? 0.6 : -0.6
                case .noise:
                    seed = seed &* 1664525 &+ 1013904223
                    sample = Double(seed >> 8) / Double(1 << 24) * 2 - 1
                }
                let envelope: Double
                if note.sustain {
                    let t = Double(i) / rate
                    envelope = min(1, t / 0.08) * min(1, (note.length - t) / 0.35)
                } else {
                    envelope = min(1, Double(i) / (rate * 0.003)) * pow(1 - progress, 2)
                }
                buffer[begin + i] += Float(sample * max(0, envelope) * note.volume)
            }
        }
        return buffer
    }

    static func wav(_ samples: [Float]) -> Data {
        var pcm = Data(capacity: samples.count * 2)
        for sample in samples {
            let clipped = Int16(max(-1, min(1, sample)) * 32000)
            withUnsafeBytes(of: clipped.littleEndian) { pcm.append(contentsOf: $0) }
        }
        func le32(_ v: UInt32) -> Data { withUnsafeBytes(of: v.littleEndian) { Data($0) } }
        func le16(_ v: UInt16) -> Data { withUnsafeBytes(of: v.littleEndian) { Data($0) } }
        var data = Data("RIFF".utf8)
        data.append(le32(UInt32(36 + pcm.count)))
        data.append(Data("WAVEfmt ".utf8))
        data.append(le32(16)); data.append(le16(1)); data.append(le16(1))
        data.append(le32(UInt32(rate))); data.append(le32(UInt32(rate) * 2))
        data.append(le16(2)); data.append(le16(16))
        data.append(Data("data".utf8)); data.append(le32(UInt32(pcm.count)))
        data.append(pcm)
        return data
    }
}

// MARK: - Sound effects

@MainActor
final class SoundFX {
    static let shared = SoundFX()

    enum Effect: CaseIterable {
        case click, key, keyAlt, space, wrong, ding, star, win, pop, whoosh, swish, tick, sticker, levelUp
        case hover, boop, back, jump, land, coin, gameOver, bell, ouch
    }

    private var pool: [Effect: [AVAudioPlayer]] = [:]
    private var cursor: [Effect: Int] = [:]
    private let voices = 4

    var enabled: Bool { UserDefaults.standard.object(forKey: "soundOn") as? Bool ?? true }

    private init() {
        for effect in Effect.allCases {
            let data = Synth.wav(Synth.render(Self.notes(for: effect)))
            pool[effect] = (0..<voices).compactMap { _ in
                let player = try? AVAudioPlayer(data: data)
                player?.prepareToPlay()
                return player
            }
        }
    }

    func play(_ effect: Effect, volume: Float = 1) {
        guard enabled, let players = pool[effect], !players.isEmpty else { return }
        let index = (cursor[effect] ?? 0) % players.count
        cursor[effect] = index + 1
        let player = players[index]
        player.currentTime = 0
        player.volume = volume
        player.play()
    }

    private static func notes(for effect: Effect) -> [Synth.Note] {
        typealias N = Synth.Note
        switch effect {
        case .click:
            return [N(freq: 760, end: 380, length: 0.07, volume: 0.45, wave: .triangle),
                    N(freq: 1500, length: 0.012, volume: 0.25, wave: .noise)]
        case .key:
            return [N(freq: 1900, end: 900, length: 0.03, volume: 0.28, wave: .triangle),
                    N(freq: 0, length: 0.012, volume: 0.22, wave: .noise)]
        case .keyAlt:
            return [N(freq: 2300, end: 1100, length: 0.03, volume: 0.26, wave: .triangle),
                    N(freq: 0, length: 0.012, volume: 0.2, wave: .noise)]
        case .space:
            return [N(freq: 700, end: 420, length: 0.05, volume: 0.32, wave: .triangle),
                    N(freq: 0, length: 0.02, volume: 0.2, wave: .noise)]
        case .wrong:
            return [N(freq: 260, end: 190, length: 0.16, volume: 0.28, wave: .square),
                    N(freq: 196, end: 150, start: 0.08, length: 0.16, volume: 0.24, wave: .square)]
        case .ouch:
            return [N(freq: 360, end: 150, length: 0.24, volume: 0.3, wave: .square),
                    N(freq: 0, length: 0.03, volume: 0.2, wave: .noise)]
        case .ding:
            return [N(freq: 880, length: 0.28, volume: 0.4), N(freq: 1320, start: 0.02, length: 0.3, volume: 0.22)]
        case .star:
            return [N(freq: 659, length: 0.22, volume: 0.4, wave: .triangle),
                    N(freq: 988, length: 0.22, volume: 0.15), N(freq: 1319, length: 0.3, volume: 0.1)]
        case .win:
            let seq: [(Double, Double)] = [(523, 0), (659, 0.12), (784, 0.24), (1047, 0.36), (784, 0.56), (1047, 0.68), (1319, 0.8)]
            return seq.map { N(freq: $0.0, start: $0.1, length: 0.28, volume: 0.35, wave: .triangle) }
                + [N(freq: 1047, start: 0.8, length: 0.6, volume: 0.2)]
        case .levelUp:
            let seq: [(Double, Double)] = [(392, 0), (523, 0.09), (659, 0.18), (784, 0.27), (1047, 0.36)]
            return seq.map { N(freq: $0.0, start: $0.1, length: 0.2, volume: 0.35, wave: .triangle) }
        case .gameOver:
            let seq: [(Double, Double)] = [(523, 0), (466, 0.16), (392, 0.32), (330, 0.48), (262, 0.66)]
            return seq.map { N(freq: $0.0, start: $0.1, length: 0.3, volume: 0.33, wave: .triangle) }
        case .pop:
            return [N(freq: 280, end: 900, length: 0.09, volume: 0.45)]
        case .boop:
            return [N(freq: 520, end: 640, length: 0.09, volume: 0.38, wave: .triangle)]
        case .back:
            return [N(freq: 640, end: 380, length: 0.09, volume: 0.34, wave: .triangle)]
        case .hover:
            return [N(freq: 1250, end: 1500, length: 0.03, volume: 0.1, wave: .triangle)]
        case .whoosh:
            return [N(freq: 0, length: 0.28, volume: 0.22, wave: .noise), N(freq: 300, end: 900, length: 0.28, volume: 0.08)]
        case .swish:
            return [N(freq: 0, length: 0.16, volume: 0.14, wave: .noise), N(freq: 500, end: 1300, length: 0.14, volume: 0.05)]
        case .tick:
            return [N(freq: 1700, length: 0.018, volume: 0.35, wave: .triangle)]
        case .jump:
            return [N(freq: 320, end: 760, length: 0.16, volume: 0.36, wave: .triangle),
                    N(freq: 640, end: 1500, start: 0.03, length: 0.12, volume: 0.1)]
        case .land:
            return [N(freq: 170, end: 80, length: 0.1, volume: 0.42, wave: .triangle),
                    N(freq: 0, length: 0.025, volume: 0.15, wave: .noise)]
        case .coin:
            return [N(freq: 988, length: 0.1, volume: 0.32, wave: .triangle), N(freq: 1319, start: 0.08, length: 0.32, volume: 0.32, wave: .triangle)]
        case .bell:
            return [N(freq: 1047, length: 0.4, volume: 0.26), N(freq: 1568, start: 0.06, length: 0.3, volume: 0.1)]
        case .sticker:
            let seq: [(Double, Double)] = [(1568, 0), (2093, 0.07), (2637, 0.14), (3136, 0.21)]
            return seq.map { N(freq: $0.0, start: $0.1, length: 0.18, volume: 0.22) }
        }
    }
}

// MARK: - Background music

/// Gentle looping tunes that are composed in code. Music is quiet by design and can be switched off.
@MainActor
final class MusicBox {
    static let shared = MusicBox()

    enum Mood {
        case meadow, quiet, arcade, focus
        var track: Track { switch self { case .arcade: .arcade; case .focus: .focus; default: .meadow } }
        var volume: Float { switch self { case .meadow: 0.30; case .quiet: 0.14; case .arcade: 0.30; case .focus: 0.27 } }
    }
    enum Track { case meadow, arcade, focus }

    private var players: [Track: AVAudioPlayer] = [:]
    private var building: Set<Track> = []
    private var desired: Mood?
    private var ducked = false

    var enabled: Bool { UserDefaults.standard.object(forKey: "musicOn") as? Bool ?? true }

    func set(_ mood: Mood?) { desired = mood; apply() }
    func refresh() { apply() }
    func duck(_ on: Bool) { ducked = on; if let mood = desired, let p = players[mood.track], p.isPlaying { p.setVolume(level(mood), fadeDuration: 0.25) } }

    private func level(_ mood: Mood) -> Float { mood.volume * (ducked ? 0.35 : 1) }

    private func apply() {
        guard enabled, let mood = desired else {
            for player in players.values where player.isPlaying { fadeOut(player) }
            return
        }
        for (track, player) in players where track != mood.track && player.isPlaying { fadeOut(player) }
        if let player = players[mood.track] {
            player.setVolume(level(mood), fadeDuration: 0.6)
            if !player.isPlaying { player.volume = 0; player.play(); player.setVolume(level(mood), fadeDuration: 1.2) }
        } else if !building.contains(mood.track) {
            let track = mood.track
            building.insert(track)
            Task { @MainActor in
                let data = await Task.detached(priority: .utility) { Self.compose(track) }.value
                building.remove(track)
                guard let player = try? AVAudioPlayer(data: data) else { return }
                player.numberOfLoops = -1
                player.prepareToPlay()
                players[track] = player
                apply()
            }
        }
    }

    private func fadeOut(_ player: AVAudioPlayer) {
        player.setVolume(0, fadeDuration: 0.6)
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(0.7))
            if player.volume < 0.01 { player.pause() }
        }
    }

    // MARK: Composition

    nonisolated private static func compose(_ track: Track) -> Data {
        typealias N = Synth.Note
        var notes: [N] = []
        let m = Synth.midi

        switch track {
        case .meadow:
            // 72 bpm, 8 bars: C  Am  F  G  C  Am  F  G
            let beat = 60.0 / 72.0, bar = beat * 4
            let chords: [[Int]] = [[60, 64, 67], [57, 60, 64], [53, 57, 60], [55, 59, 62]]
            let roots = [48, 45, 41, 43]
            let phrase: [[Int?]] = [
                [76, nil, 79, nil, 81, nil, 79, nil], [76, nil, 74, nil, 72, nil, nil, nil],
                [77, nil, 81, nil, 79, nil, 77, nil], [74, nil, 76, nil, 79, nil, nil, nil],
            ]
            for b in 0..<8 {
                let start = Double(b) * bar
                let chord = chords[b % 4]
                for tone in chord { notes.append(N(freq: m(tone), start: start, length: bar * 0.98, volume: 0.07, wave: .sine, sustain: true)) }
                notes.append(N(freq: m(roots[b % 4]), start: start, length: beat * 1.6, volume: 0.2, wave: .triangle))
                notes.append(N(freq: m(roots[b % 4]), start: start + beat * 2, length: beat * 1.6, volume: 0.14, wave: .triangle))
                let pattern = [0, 1, 2, 1, 2, 1, 0, 1]
                for (i, p) in pattern.enumerated() {
                    notes.append(N(freq: m(chord[p] + 12), start: start + Double(i) * beat / 2, length: beat * 0.9, volume: 0.07, wave: .triangle))
                }
                if b % 2 == 1 {
                    for (i, tone) in phrase[(b / 2) % 4].enumerated() {
                        if let tone { notes.append(N(freq: m(tone), start: start + Double(i) * beat / 2, length: beat * 1.1, volume: 0.1, wave: .sine)) }
                    }
                }
            }
            return Synth.wav(Synth.render(notes, minLength: bar * 8))
        case .arcade:
            // 120 bpm, 8 bars: C  G  Am  F  C  G  F  G
            let beat = 0.5, bar = beat * 4
            let chords: [[Int]] = [[60, 64, 67], [59, 62, 67], [57, 60, 64], [60, 65, 69], [60, 64, 67], [59, 62, 67], [60, 65, 69], [59, 62, 67]]
            let roots = [36, 43, 45, 41, 36, 43, 41, 43]
            for b in 0..<8 {
                let start = Double(b) * bar
                let chord = chords[b]
                for i in 0..<8 {
                    notes.append(N(freq: m(roots[b]), start: start + Double(i) * beat / 2, length: beat * 0.4, volume: 0.1, wave: .square))
                }
                for i in 0..<16 {
                    let tone = chord[[0, 1, 2, 1][i % 4]] + (i % 8 < 4 ? 12 : 24)
                    notes.append(N(freq: m(tone), start: start + Double(i) * beat / 4, length: beat * 0.35, volume: 0.07, wave: .triangle))
                }
                for i in 0..<4 {
                    notes.append(N(freq: 120, end: 45, start: start + Double(i) * beat, length: 0.13, volume: 0.3, wave: .sine))
                    notes.append(N(freq: 0, start: start + Double(i) * beat + beat / 2, length: 0.04, volume: 0.07, wave: .noise))
                }
                if b % 2 == 1 {
                    let lead = [76, 79, 81, 79, 76, 74, 72, 74]
                    for (i, tone) in lead.enumerated() {
                        notes.append(N(freq: m(tone + (b % 4 == 3 ? 2 : 0)), start: start + Double(i) * beat / 2, length: beat * 0.45, volume: 0.09, wave: .square))
                    }
                }
            }
            return Synth.wav(Synth.render(notes, minLength: bar * 8))
        case .focus:
            // 92 bpm lo-fi groove, 8 bars: Am7  Dm7  G7  Cmaj7  Am7  Dm7  G7  Cmaj7
            let beat = 60.0 / 92, bar = beat * 4
            let chords: [[Int]] = [[57, 60, 64, 67], [53, 57, 60, 64], [55, 59, 62, 65], [52, 55, 59, 60]]
            let roots = [45, 38, 43, 36]
            let lead: [[Int?]] = [
                [76, nil, 72, nil, 74, nil, nil, 71], [72, nil, 69, nil, nil, nil, 67, nil],
                [74, nil, 71, nil, 67, nil, nil, nil], [72, nil, nil, 76, nil, 74, nil, nil],
            ]
            for b in 0..<8 {
                let start = Double(b) * bar
                let chord = chords[b % 4]
                for tone in chord { notes.append(N(freq: m(tone), start: start, length: bar * 0.98, volume: 0.05, wave: .sine, sustain: true)) }
                notes.append(N(freq: m(roots[b % 4]), start: start, length: beat * 1.5, volume: 0.22, wave: .triangle))
                notes.append(N(freq: m(roots[b % 4]), start: start + beat * 2.5, length: beat * 1.0, volume: 0.15, wave: .triangle))
                for (i, p) in [0, 2, 1, 3, 2, 1, 3, 2].enumerated() {
                    notes.append(N(freq: m(chord[p] + 12), start: start + Double(i) * beat / 2, length: beat * 0.7, volume: 0.055, wave: .triangle))
                }
                // soft drums: kick on 1 and the "and" of 3, snare-ish brush on 2 and 4, light hats
                notes.append(N(freq: 110, end: 45, start: start, length: 0.14, volume: 0.28, wave: .sine))
                notes.append(N(freq: 110, end: 45, start: start + beat * 2.5, length: 0.14, volume: 0.22, wave: .sine))
                for snare in [1.0, 3.0] { notes.append(N(freq: 0, start: start + beat * snare, length: 0.09, volume: 0.08, wave: .noise)) }
                for i in 0..<8 { notes.append(N(freq: 0, start: start + Double(i) * beat / 2, length: 0.02, volume: i % 2 == 0 ? 0.035 : 0.05, wave: .noise)) }
                if b % 2 == 1 {
                    for (i, tone) in lead[(b / 2) % 4].enumerated() {
                        if let tone { notes.append(N(freq: m(tone), start: start + Double(i) * beat / 2, length: beat * 1.2, volume: 0.09, wave: .sine)) }
                    }
                }
            }
            return Synth.wav(Synth.render(notes, minLength: bar * 8))
        }
    }
}

// MARK: - Read-aloud voice

@MainActor
final class Speaker: NSObject, AVSpeechSynthesizerDelegate {
    static let shared = Speaker()
    private let synth = AVSpeechSynthesizer()
    /// Friendly voices that suit children, in the order they are offered.
    /// Child-like and friendly voices first. Downloaded Enhanced or Premium versions are always used when present.
    static let preferred = ["Joelle", "Noelle", "Ava", "Zoe", "Allison", "Nicky", "Flo", "Sandy", "Shelley", "Junior", "Superstar", "Kathy", "Samantha"]
    private static let novelty: Set<String> = ["Junior", "Superstar"]

    private func rank(_ voice: AVSpeechSynthesisVoice) -> Int {
        voice.quality == .premium ? 2 : (voice.quality == .enhanced ? 1 : 0)
    }

    /// The best installed version of a voice, preferring Premium over Enhanced over standard.
    private func installed(_ name: String) -> AVSpeechSynthesisVoice? {
        AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language == "en-US" && ($0.name == name || $0.name.hasPrefix(name + " ")) }
            .max { rank($0) < rank($1) }
    }

    /// The preferred voices that are installed on this Mac, natural-sounding ones first.
    var available: [String] {
        let found = Self.preferred.enumerated().compactMap { index, name in installed(name).map { (index, name, rank($0)) } }
        return found.sorted { $0.2 != $1.2 ? $0.2 > $1.2 : $0.0 < $1.0 }.map(\.1)
    }

    var chosenName: String {
        let saved = UserDefaults.standard.string(forKey: "voiceName") ?? ""
        return available.contains(saved) ? saved : (available.first ?? "Samantha")
    }

    var enabled: Bool { UserDefaults.standard.object(forKey: "voiceOn") as? Bool ?? true }

    override private init() {
        super.init()
        synth.delegate = self
    }

    /// Speak text. `force` is for the "read to me" buttons, which work even when auto-read is off.
    func say(_ text: String, force: Bool = false) {
        guard force || enabled else { return }
        stop()
        let utterance = AVSpeechUtterance(string: text)
        let name = chosenName
        utterance.voice = installed(name) ?? AVSpeechSynthesisVoice(language: "en-US")
        let natural = installed(name).map { rank($0) > 0 } ?? false
        utterance.rate = natural ? 0.48 : 0.5
        utterance.pitchMultiplier = (Self.novelty.contains(name) || natural) ? 1.0 : 1.2
        utterance.volume = 0.95
        MusicBox.shared.duck(true)
        synth.speak(utterance)
    }

    func stop() {
        if synth.isSpeaking { synth.stopSpeaking(at: .immediate) }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in MusicBox.shared.duck(false) }
    }
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in MusicBox.shared.duck(false) }
    }
}

// MARK: - Controls

/// Round buttons that switch music, sound effects and the read-aloud voice on or off.
struct AudioControls: View {
    @AppStorage("musicOn") private var musicOn = true
    @AppStorage("soundOn") private var soundOn = true
    @AppStorage("voiceOn") private var voiceOn = true

    var body: some View {
        HStack(spacing: 8) {
            button(on: musicOn, icon: "music.note", help: musicOn ? "Turn music off" : "Turn music on") {
                musicOn.toggle(); MusicBox.shared.refresh()
            }
            button(on: soundOn, icon: "speaker.wave.2.fill", help: soundOn ? "Turn sounds off" : "Turn sounds on") {
                soundOn.toggle(); if soundOn { SoundFX.shared.play(.pop) }
            }
            button(on: voiceOn, icon: "person.wave.2.fill", help: voiceOn ? "Turn the reading voice off" : "Turn the reading voice on") {
                voiceOn.toggle()
                if voiceOn { Speaker.shared.say("Hi! I can read to you.") } else { Speaker.shared.stop() }
            }
        }
    }

    private func button(on: Bool, icon: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                Image(systemName: icon).font(.system(size: 15, weight: .bold))
                if !on {
                    Rectangle().fill(Clay.coral).frame(width: 24, height: 3).rotationEffect(.degrees(-45))
                }
            }
            .frame(width: 40, height: 40)
            .background(Circle().fill(Color.white.opacity(on ? 0.9 : 0.6)))
            .foregroundStyle(Clay.ink.opacity(on ? 1 : 0.55))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(help)
        .help(help)
    }
}

/// A round "read to me" button used next to text.
struct ReadAloudButton: View {
    let text: String
    var body: some View {
        Button {
            SoundFX.shared.play(.bell, volume: 0.6)
            Speaker.shared.say(text, force: true)
        } label: {
            Label("Read to me", systemImage: "speaker.wave.3.fill")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(Clay.sky.opacity(0.85), in: Capsule())
                .foregroundStyle(Clay.ink)
        }
        .buttonStyle(ClayPress())
        .help("Read this out loud")
    }
}

/// Text size choices for lessons.
enum TextScale {
    static let names = ["Normal", "Big", "Huge"]
    static let values: [Double] = [1.0, 1.25, 1.5]
    static func name(_ scale: Double) -> String {
        names[values.enumerated().min { abs($0.element - scale) < abs($1.element - scale) }?.offset ?? 1]
    }
    static func value(_ name: String) -> Double { values[names.firstIndex(of: name) ?? 1] }
    static func next(_ scale: Double) -> Double {
        let index = names.firstIndex(of: Self.name(scale)) ?? 1
        return values[(index + 1) % values.count]
    }
}
