import CoreGraphics
import Foundation

/// Deterministic SplitMix64 PRNG so glyph ink properties are 100% reproducible
/// across document reopen, zoom, preview, and offscreen PNG/PDF export.
struct SplitMix64: Sendable {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E37_79B9_7F4A_7C15 : seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// Returns a deterministic Double in `[0.0, 1.0)`.
    mutating func nextUnitDouble() -> Double {
        let upper53 = next() >> 11
        return Double(upper53) / Double(1 << 53)
    }

    /// Returns a deterministic Double in `[-1.0, 1.0]`.
    mutating func nextSignedUnitDouble() -> Double {
        (nextUnitDouble() * 2.0) - 1.0
    }
}

/// Deterministic per-glyph ink characteristics computed purely from persisted `renderSeed`,
/// character position, and Unicode scalar value.
struct InkGlyphProfile: Equatable, Sendable {
    let opacity: CGFloat
    let baselineOffsetY: CGFloat
    let rotationRadians: CGFloat
    let doubleStrikeOffsetX: CGFloat
    let doubleStrikeOffsetY: CGFloat
    let doubleStrikeOpacity: CGFloat

    static func deterministic(
        renderSeed: UInt64,
        utf16Offset: Int,
        scalarValue: UInt32,
        minOpacity: Double,
        maxOpacity: Double,
        verticalJitterAmplitude: Double,
        rotationJitterRadians: Double,
        doubleStrikeAlpha: Double
    ) -> InkGlyphProfile {
        // Combine document seed, character position, and Unicode scalar cleanly.
        let mixedSeed = renderSeed
            ^ (UInt64(bitPattern: Int64(utf16Offset)) &* 0xD6E8_FEB8_6659_FD93)
            ^ (UInt64(scalarValue) &* 0xA076_1D64_78BD_642F)

        var rng = SplitMix64(seed: mixedSeed)

        // Tighten jitter amplitude for CJK ideographs & full-width punctuation
        // so Chinese/Japanese/Korean paragraphs remain crisp and legible.
        let isCJK = Self.isCJKScalar(scalarValue)
        let jitterFactor = isCJK ? 0.50 : 1.0
        let rotationFactor = isCJK ? 0.42 : 1.0

        let clampedMin = max(0.1, min(minOpacity, maxOpacity))
        let clampedMax = min(1.0, max(minOpacity, maxOpacity))
        let opacity = clampedMin + rng.nextUnitDouble() * (clampedMax - clampedMin)

        let baselineOffsetY = rng.nextSignedUnitDouble() * verticalJitterAmplitude * jitterFactor
        let rotationRadians = rng.nextSignedUnitDouble() * rotationJitterRadians * rotationFactor

        // Subtle ribbon-weave micro bleed impression.
        let strikeX = rng.nextSignedUnitDouble() * 0.22
        let strikeY = rng.nextSignedUnitDouble() * 0.22
        let strikeOpacity = opacity * max(0.0, min(0.35, doubleStrikeAlpha))

        return InkGlyphProfile(
            opacity: CGFloat(opacity),
            baselineOffsetY: CGFloat(baselineOffsetY),
            rotationRadians: CGFloat(rotationRadians),
            doubleStrikeOffsetX: CGFloat(strikeX),
            doubleStrikeOffsetY: CGFloat(strikeY),
            doubleStrikeOpacity: CGFloat(strikeOpacity)
        )
    }

    static func isCJKScalar(_ value: UInt32) -> Bool {
        switch value {
        case 0x2E80...0x9FFF,     // CJK Radicals, Symbols, Hiragana, Katakana, Unified Ideographs
             0xAC00...0xD7AF,     // Hangul Syllables
             0xF900...0xFAFF,     // CJK Compatibility Ideographs
             0xFE30...0xFE4F,     // CJK Compatibility Forms
             0xFF00...0xFFEF,     // Halfwidth and Fullwidth Forms
             0x20000...0x2FA1F:   // CJK Extensions B-F
            return true
        default:
            return false
        }
    }

    static func generateInitialSeed() -> Int64 {
        var value = Int64.random(in: Int64.min...Int64.max)
        if value == 0 {
            value = 42_019_867
        }
        return value
    }
}
