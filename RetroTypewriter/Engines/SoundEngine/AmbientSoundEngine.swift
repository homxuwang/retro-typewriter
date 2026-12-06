import AVFoundation
import Foundation
import Observation

enum AmbientSoundscape: String, CaseIterable, Identifiable, Codable, Sendable {
    case off
    case rain
    case fireplace
    case cafe

    var id: String { rawValue }

    var localizationKey: String {
        switch self {
        case .off: return "ambient.sound.off"
        case .rain: return "ambient.sound.rain"
        case .fireplace: return "ambient.sound.fireplace"
        case .cafe: return "ambient.sound.cafe"
        }
    }

    var systemImage: String {
        switch self {
        case .off: return "speaker.slash"
        case .rain: return "cloud.rain"
        case .fireplace: return "flame"
        case .cafe: return "cup.and.saucer"
        }
    }
}

/// Synthesizes seamless, zero-copyright cozy ambient soundscapes (Rain, Fireplace, Quiet Cafe)
/// on an independent `.ambient` `AVAudioEngine` so background music and mechanical keystrokes blend naturally.
@MainActor
@Observable
final class AmbientSoundEngine {
    private static let trackKey = "retro.ambient.selectedTrack"
    private static let volumeKey = "retro.ambient.volume"
    static let sampleRate: Double = 44_100.0

    private(set) var activeSoundscape: AmbientSoundscape = .off
    var volume: Float = 0.35 {
        didSet {
            let clamped = max(0.0, min(1.0, volume))
            audioEngine.mainMixerNode.outputVolume = clamped
            userDefaults.set(Double(clamped), forKey: Self.volumeKey)
        }
    }

    private let audioEngine = AVAudioEngine()
    private let playerNode = AVAudioPlayerNode()
    private let audioFormat: AVAudioFormat
    private var cachedBuffers: [AmbientSoundscape: AVAudioPCMBuffer] = [:]
    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        self.audioFormat = AVAudioFormat(
            standardFormatWithSampleRate: Self.sampleRate,
            channels: 1
        )!
        let storedVolume = userDefaults.object(forKey: Self.volumeKey) as? Double
        self.volume = Float(storedVolume ?? 0.35)

        audioEngine.attach(playerNode)
        audioEngine.connect(playerNode, to: audioEngine.mainMixerNode, format: audioFormat)
        audioEngine.mainMixerNode.outputVolume = volume
        audioEngine.prepare()
    }

    deinit {
        audioEngine.stop()
    }

    func select(_ soundscape: AmbientSoundscape) {
        activeSoundscape = soundscape
        userDefaults.set(soundscape.rawValue, forKey: Self.trackKey)

        guard soundscape != .off else {
            stopPlayback()
            return
        }

        let buffer: AVAudioPCMBuffer
        if let cached = cachedBuffers[soundscape] {
            buffer = cached
        } else {
            let synthesized = Self.synthesizeLoopBuffer(for: soundscape, format: audioFormat)
            cachedBuffers[soundscape] = synthesized
            buffer = synthesized
        }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try session.setActive(true, options: [])
            if !audioEngine.isRunning {
                try audioEngine.start()
            }
            playerNode.stop()
            playerNode.scheduleBuffer(buffer, at: nil, options: [.loops], completionHandler: nil)
            playerNode.play()
        } catch {
            // Gracefully stay silent if audio hardware is temporarily unavailable.
        }
    }

    func stopPlayback() {
        playerNode.stop()
        if audioEngine.isRunning {
            audioEngine.pause()
        }
    }

    /// Generates a seamless 4-second procedural PCM loop with crossfaded boundary edges.
    nonisolated static func synthesizeLoopBuffer(
        for soundscape: AmbientSoundscape,
        format: AVAudioFormat,
        durationSeconds: Double = 4.0
    ) -> AVAudioPCMBuffer {
        let frameCount = AVAudioFrameCount(max(1, Int(durationSeconds * format.sampleRate)))
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount)!
        buffer.frameLength = frameCount
        guard let channel = buffer.floatChannelData?[0] else { return buffer }

        let total = Int(frameCount)
        var raw = [Float](repeating: 0, count: total)

        switch soundscape {
        case .off:
            return buffer

        case .rain:
            // Warm Paul Kellet pink-noise rainfall with gentle low-pass smoothing
            var rng = SplitMix64(seed: 70_001)
            var b0 = 0.0, b1 = 0.0, b2 = 0.0
            var lowpass = 0.0
            for i in 0..<total {
                let white = rng.nextSignedUnitDouble()
                b0 = 0.99765 * b0 + white * 0.0990460
                b1 = 0.96300 * b1 + white * 0.2965164
                b2 = 0.57000 * b2 + white * 1.0526913
                let pink = (b0 + b1 + b2 + white * 0.1848) * 0.08
                lowpass = lowpass * 0.72 + pink * 0.28
                let drop = rng.nextUnitDouble() > 0.9993 ? rng.nextSignedUnitDouble() * 0.18 : 0.0
                raw[i] = Float(max(-0.85, min(0.85, lowpass + drop)))
            }

        case .fireplace:
            // Deep warm hearth brown-noise rumble + soft sporadic timber crackles
            var rng = SplitMix64(seed: 80_003)
            var brown = 0.0
            var crackleEnv = 0.0
            for i in 0..<total {
                let white = rng.nextSignedUnitDouble()
                brown = (brown + white * 0.032) * 0.988
                if rng.nextUnitDouble() > 0.9995 {
                    crackleEnv = 0.28 + rng.nextUnitDouble() * 0.24
                }
                crackleEnv *= 0.965
                let crackle = white * crackleEnv * 0.55
                raw[i] = Float(max(-0.85, min(0.85, brown * 1.45 + crackle)))
            }

        case .cafe:
            // Soft muffled cafe room warmth + subtle slow organic swell
            var rng = SplitMix64(seed: 90_007)
            var lp1 = 0.0
            var lp2 = 0.0
            for i in 0..<total {
                let t = Double(i) / format.sampleRate
                let white = rng.nextSignedUnitDouble()
                lp1 = lp1 * 0.88 + white * 0.12
                lp2 = lp2 * 0.94 + lp1 * 0.06
                let roomSwell = 0.78 + 0.22 * sin(2.0 * .pi * 0.25 * t)
                let softClink = rng.nextUnitDouble() > 0.99985
                    ? sin(2.0 * .pi * 1_850.0 * t) * 0.14
                    : 0.0
                raw[i] = Float(max(-0.85, min(0.85, lp2 * 1.55 * roomSwell + softClink)))
            }
        }

        // Crossfade first/last 6% of loop so repeat boundary is completely click-free.
        let fadeLen = max(1, min(total / 16, Int(format.sampleRate * 0.18)))
        for i in 0..<total {
            if i < fadeLen {
                let alpha = Float(i) / Float(fadeLen)
                let tailIdx = total - fadeLen + i
                channel[i] = raw[i] * alpha + raw[tailIdx] * (1.0 - alpha)
            } else {
                channel[i] = raw[i]
            }
        }
        return buffer
    }
}
