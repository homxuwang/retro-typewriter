import AVFoundation
import Foundation

/// Generates pre-decoded PCM audio buffers for vintage mechanical typewriter sounds
/// as a zero-copyright, ultra-low-latency built-in sound pack when external studio
/// recordings are not yet placed in `Resources/Sounds/`.
enum MechanicalSoundSynthesizer {
    static let sampleRate: Double = 44_100.0

    static func buildDefaultBuffers(format: AVAudioFormat) -> [TypewriterSoundCue: [AVAudioPCMBuffer]] {
        let keyVariants = (0..<6).map { variant in
            synthesizeKeyStrike(format: format, variantIndex: variant)
        }
        return [
            .keyStrike: keyVariants,
            .space: [synthesizeSpaceBar(format: format)],
            .backspace: [synthesizeBackspace(format: format)],
            .carriageReturn: [synthesizeCarriageReturn(format: format)],
            .marginBell: [synthesizeMarginBell(format: format)],
            .platenRoll: [synthesizePlatenRoll(format: format)],
            .paperEject: [synthesizePaperEject(format: format)],
            .waxSealStamp: [synthesizeWaxSealStamp(format: format)]
        ]
    }

    private static func makeBuffer(format: AVAudioFormat, duration: Double, fill: (Int, Double) -> Float) -> AVAudioPCMBuffer {
        let frameCount = AVAudioFrameCount(max(1, Int(duration * sampleRate)))
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount)!
        buffer.frameLength = frameCount
        guard let channel = buffer.floatChannelData?[0] else { return buffer }

        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            channel[i] = max(-0.92, min(0.92, fill(i, t)))
        }
        return buffer
    }

    /// Sharp metallic hammer clack + dampened rubber platen thud + spring click.
    private static func synthesizeKeyStrike(format: AVAudioFormat, variantIndex: Int) -> AVAudioPCMBuffer {
        var rng = SplitMix64(seed: UInt64(10_007 + variantIndex * 997))
        let pitchScale = 0.94 + Double(variantIndex) * 0.026
        let bodyFreq = 195.0 * pitchScale
        let metalFreq = 2_450.0 * pitchScale
        let overtoneFreq = 4_180.0 * pitchScale

        return makeBuffer(format: format, duration: 0.072) { _, t in
            let noise = rng.nextSignedUnitDouble()
            // Initial steel-on-ribbon snap (0–10ms)
            let snapEnv = exp(-t * 260.0)
            let snap = noise * snapEnv * 0.58

            // Platen thud (180–230Hz damped body resonance)
            let bodyEnv = exp(-t * 78.0)
            let body = sin(2.0 * .pi * bodyFreq * t) * bodyEnv * 0.42

            // Crisp typebar metallic ping
            let metalEnv = exp(-t * 145.0)
            let metal = (sin(2.0 * .pi * metalFreq * t) * 0.16 + sin(2.0 * .pi * overtoneFreq * t) * 0.08) * metalEnv

            // Secondary key return tick around 28ms
            let tickTime = t - 0.028
            let tick = tickTime > 0 ? (noise * exp(-tickTime * 340.0) * 0.14) : 0.0

            return Float((snap + body + metal + tick) * 0.72)
        }
    }

    /// Deeper, heavier space bar thump with lower resonant frequency.
    private static func synthesizeSpaceBar(format: AVAudioFormat) -> AVAudioPCMBuffer {
        var rng = SplitMix64(seed: 20_219)
        return makeBuffer(format: format, duration: 0.095) { _, t in
            let noise = rng.nextSignedUnitDouble()
            let thud = sin(2.0 * .pi * 128.0 * t) * exp(-t * 52.0) * 0.55
            let clunk = sin(2.0 * .pi * 640.0 * t) * exp(-t * 120.0) * 0.22
            let transient = noise * exp(-t * 190.0) * 0.36
            return Float((thud + clunk + transient) * 0.75)
        }
    }

    /// Tight mechanical escapement ratchet click for backspace.
    private static func synthesizeBackspace(format: AVAudioFormat) -> AVAudioPCMBuffer {
        var rng = SplitMix64(seed: 30_491)
        return makeBuffer(format: format, duration: 0.065) { _, t in
            let noise = rng.nextSignedUnitDouble()
            let click1 = (noise * 0.4 + sin(2.0 * .pi * 1_650.0 * t) * 0.35) * exp(-t * 210.0)
            let dt = t - 0.018
            let click2 = dt > 0 ? (sin(2.0 * .pi * 1_120.0 * dt) * 0.25 * exp(-dt * 230.0)) : 0.0
            return Float((click1 + click2) * 0.65)
        }
    }

    /// Carriage rail zip + end-stop clunk + ratchet line-feed ticks.
    private static func synthesizeCarriageReturn(format: AVAudioFormat) -> AVAudioPCMBuffer {
        var rng = SplitMix64(seed: 41_117)
        return makeBuffer(format: format, duration: 0.34) { _, t in
            let noise = rng.nextSignedUnitDouble()
            // Rail glide swoosh (0.0s – 0.20s)
            let glideEnv = t < 0.20 ? sin((t / 0.20) * .pi) : 0.0
            let glide = (noise * 0.26 + sin(2.0 * .pi * (380.0 + t * 520.0) * t) * 0.09) * glideEnv

            // Platen ratchet ticks (0.02s, 0.05s, 0.08s)
            var ratchet = 0.0
            for tickStart in [0.02, 0.055, 0.09] {
                let dt = t - tickStart
                if dt > 0 && dt < 0.02 {
                    ratchet += (noise * 0.25 + sin(2.0 * .pi * 1_900.0 * dt) * 0.2) * exp(-dt * 280.0)
                }
            }

            // Carriage end-stop mechanical thud at 0.21s
            let stopT = t - 0.21
            let stopThud = stopT > 0
                ? (sin(2.0 * .pi * 145.0 * stopT) * 0.55 + noise * 0.32) * exp(-stopT * 62.0)
                : 0.0

            return Float((glide + ratchet + stopThud) * 0.70)
        }
    }

    /// Warm vintage brass margin bell with realistic inharmonic overtones.
    private static func synthesizeMarginBell(format: AVAudioFormat) -> AVAudioPCMBuffer {
        return makeBuffer(format: format, duration: 0.52) { _, t in
            let attack = min(1.0, t / 0.003)
            let f1 = sin(2.0 * .pi * 2_180.0 * t) * exp(-t * 7.5) * 0.42
            let f2 = sin(2.0 * .pi * 4_390.0 * t) * exp(-t * 11.0) * 0.22
            let f3 = sin(2.0 * .pi * 6_510.0 * t) * exp(-t * 18.0) * 0.10
            let ping = sin(2.0 * .pi * 1_090.0 * t) * exp(-t * 28.0) * 0.08
            return Float(attack * (f1 + f2 + f3 + ping) * 0.65)
        }
    }

    /// Soft paper feed & rubber platen roll sound.
    private static func synthesizePlatenRoll(format: AVAudioFormat) -> AVAudioPCMBuffer {
        var rng = SplitMix64(seed: 55_313)
        return makeBuffer(format: format, duration: 0.22) { _, t in
            let noise = rng.nextSignedUnitDouble()
            let env = sin(min(1.0, t / 0.22) * .pi)
            let paperFriction = noise * 0.22 * env
            let ticks = sin(2.0 * .pi * 48.0 * t) > 0.85 ? (noise * 0.18 * env) : 0.0
            return Float((paperFriction + ticks) * 0.65)
        }
    }

    /// Quick crisp paper pull-out swoosh.
    private static func synthesizePaperEject(format: AVAudioFormat) -> AVAudioPCMBuffer {
        var rng = SplitMix64(seed: 67_819)
        return makeBuffer(format: format, duration: 0.26) { _, t in
            let noise = rng.nextSignedUnitDouble()
            let env = pow(sin(min(1.0, t / 0.26) * .pi), 0.7)
            let rustle = noise * (0.28 + 0.12 * sin(2.0 * .pi * 14.0 * t)) * env
            return Float(rustle * 0.70)
        }
    }

    /// Warm, weighty brass stamp pressing softly into melted wax.
    private static func synthesizeWaxSealStamp(format: AVAudioFormat) -> AVAudioPCMBuffer {
        var rng = SplitMix64(seed: 78_901)
        return makeBuffer(format: format, duration: 0.18) { _, t in
            let noise = rng.nextSignedUnitDouble()
            let thump = sin(2.0 * .pi * (112.0 - t * 140.0) * t) * exp(-t * 34.0) * 0.65
            let brassTouch = sin(2.0 * .pi * 780.0 * t) * exp(-t * 95.0) * 0.14
            let waxPress = noise * exp(-t * 48.0) * 0.20
            return Float((thump + brassTouch + waxPress) * 0.75)
        }
    }
}
