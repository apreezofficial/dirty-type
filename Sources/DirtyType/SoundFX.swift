import AVFoundation
import SwiftUI

/// Every sound is synthesized in code, so there are no audio files to ship and nothing to download.
@MainActor
final class SoundFX {
    static let shared = SoundFX()

    enum Effect: CaseIterable {
        case click, key, keyAlt, wrong, ding, star, win, pop, whoosh, tick, sticker, levelUp
    }

    private var pool: [Effect: [AVAudioPlayer]] = [:]
    private var cursor: [Effect: Int] = [:]
    private let voices = 4

    var enabled: Bool { UserDefaults.standard.object(forKey: "soundOn") as? Bool ?? true }

    private init() {
        for effect in Effect.allCases {
            let data = Self.wav(for: effect)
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

    // MARK: Synthesis

    private struct Note { var freq: Double; var end: Double? = nil; var start = 0.0; var length: Double; var volume = 0.5; var wave: Wave = .sine }
    private enum Wave { case sine, triangle, square, noise }

    private static let rate = 44100.0

    private static func wav(for effect: Effect) -> Data {
        let notes: [Note]
        switch effect {
        case .click:
            notes = [Note(freq: 760, end: 380, length: 0.07, volume: 0.45, wave: .triangle),
                     Note(freq: 1500, length: 0.012, volume: 0.25, wave: .noise)]
        case .key:
            notes = [Note(freq: 1900, end: 900, length: 0.03, volume: 0.28, wave: .triangle),
                     Note(freq: 0, length: 0.012, volume: 0.22, wave: .noise)]
        case .keyAlt:
            notes = [Note(freq: 2300, end: 1100, length: 0.03, volume: 0.26, wave: .triangle),
                     Note(freq: 0, length: 0.012, volume: 0.2, wave: .noise)]
        case .wrong:
            notes = [Note(freq: 260, end: 190, length: 0.16, volume: 0.28, wave: .square),
                     Note(freq: 196, end: 150, start: 0.08, length: 0.16, volume: 0.24, wave: .square)]
        case .ding:
            notes = [Note(freq: 880, length: 0.28, volume: 0.4), Note(freq: 1320, start: 0.02, length: 0.3, volume: 0.22)]
        case .star:
            notes = [Note(freq: 659, length: 0.22, volume: 0.4, wave: .triangle),
                     Note(freq: 988, start: 0.0, length: 0.22, volume: 0.15),
                     Note(freq: 1319, start: 0.0, length: 0.3, volume: 0.1)]
        case .win:
            let seq: [(Double, Double)] = [(523, 0), (659, 0.12), (784, 0.24), (1047, 0.36), (784, 0.56), (1047, 0.68), (1319, 0.8)]
            notes = seq.map { Note(freq: $0.0, start: $0.1, length: 0.28, volume: 0.35, wave: .triangle) }
                + [Note(freq: 1047, start: 0.8, length: 0.6, volume: 0.2)]
        case .levelUp:
            let seq: [(Double, Double)] = [(392, 0), (523, 0.09), (659, 0.18), (784, 0.27), (1047, 0.36)]
            notes = seq.map { Note(freq: $0.0, start: $0.1, length: 0.2, volume: 0.35, wave: .triangle) }
        case .pop:
            notes = [Note(freq: 280, end: 900, length: 0.09, volume: 0.45)]
        case .whoosh:
            notes = [Note(freq: 0, length: 0.28, volume: 0.22, wave: .noise), Note(freq: 300, end: 900, length: 0.28, volume: 0.08)]
        case .tick:
            notes = [Note(freq: 1700, length: 0.018, volume: 0.35, wave: .triangle)]
        case .sticker:
            let seq: [(Double, Double)] = [(1568, 0), (2093, 0.07), (2637, 0.14), (3136, 0.21)]
            notes = seq.map { Note(freq: $0.0, start: $0.1, length: 0.18, volume: 0.22) }
        }
        return encode(render(notes))
    }

    private static func render(_ notes: [Note]) -> [Float] {
        let total = notes.map { $0.start + $0.length }.max() ?? 0.1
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
                // quick attack, exponential-style decay
                let attack = min(1, Double(i) / (rate * 0.003))
                let decay = pow(1 - progress, 2)
                buffer[begin + i] += Float(sample * attack * decay * note.volume)
            }
        }
        return buffer
    }

    private static func encode(_ samples: [Float]) -> Data {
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

/// A small speaker button that mutes or unmutes every sound in the app.
struct SoundToggle: View {
    @AppStorage("soundOn") private var soundOn = true
    var body: some View {
        Button {
            soundOn.toggle()
            if soundOn { SoundFX.shared.play(.pop) }
        } label: {
            Image(systemName: soundOn ? "speaker.wave.2.fill" : "speaker.slash.fill")
                .font(.system(size: 16, weight: .bold))
                .frame(width: 40, height: 40)
                .background(Circle().fill(Color.white.opacity(0.85)))
                .foregroundStyle(Clay.ink)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(soundOn ? "Sounds on" : "Sounds off")
        .help(soundOn ? "Turn sounds off" : "Turn sounds on")
    }
}
