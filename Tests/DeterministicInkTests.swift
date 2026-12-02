import XCTest
@testable import RetroTypewriter

final class DeterministicInkTests: XCTestCase {
    func testSameSeedAndPositionProducesIdenticalInkProfile() {
        let seed: UInt64 = 0xCAFE_BABE_1234_5678
        let first = InkGlyphProfile.deterministic(
            renderSeed: seed,
            utf16Offset: 12,
            scalarValue: UnicodeScalar("a").value,
            minOpacity: 0.86,
            maxOpacity: 0.96,
            verticalJitterAmplitude: 0.45,
            rotationJitterRadians: 0.014,
            doubleStrikeAlpha: 0.14
        )
        let second = InkGlyphProfile.deterministic(
            renderSeed: seed,
            utf16Offset: 12,
            scalarValue: UnicodeScalar("a").value,
            minOpacity: 0.86,
            maxOpacity: 0.96,
            verticalJitterAmplitude: 0.45,
            rotationJitterRadians: 0.014,
            doubleStrikeAlpha: 0.14
        )

        XCTAssertEqual(first, second)
        XCTAssertGreaterThanOrEqual(first.opacity, 0.86)
        XCTAssertLessThanOrEqual(first.opacity, 0.96)
    }

    func testDifferentSeedsProduceDistinctInkProfiles() {
        let a = InkGlyphProfile.deterministic(
            renderSeed: 1001,
            utf16Offset: 5,
            scalarValue: UnicodeScalar("T").value,
            minOpacity: 0.62,
            maxOpacity: 0.96,
            verticalJitterAmplitude: 0.5,
            rotationJitterRadians: 0.015,
            doubleStrikeAlpha: 0.15
        )
        let b = InkGlyphProfile.deterministic(
            renderSeed: 2002,
            utf16Offset: 5,
            scalarValue: UnicodeScalar("T").value,
            minOpacity: 0.62,
            maxOpacity: 0.96,
            verticalJitterAmplitude: 0.5,
            rotationJitterRadians: 0.015,
            doubleStrikeAlpha: 0.15
        )

        XCTAssertNotEqual(a, b)
    }

    func testCJKCharactersHaveTightenedJitterBounds() {
        let cjkScalar = UnicodeScalar("纸").value
        XCTAssertTrue(InkGlyphProfile.isCJKScalar(cjkScalar))
        XCTAssertFalse(InkGlyphProfile.isCJKScalar(UnicodeScalar("A").value))

        let amplitude = 0.5
        let rotationMax = 0.02
        for offset in 0..<64 {
            let profile = InkGlyphProfile.deterministic(
                renderSeed: 99_991,
                utf16Offset: offset,
                scalarValue: cjkScalar,
                minOpacity: 0.82,
                maxOpacity: 0.96,
                verticalJitterAmplitude: amplitude,
                rotationJitterRadians: rotationMax,
                doubleStrikeAlpha: 0.14
            )
            XCTAssertLessThanOrEqual(abs(profile.baselineOffsetY), CGFloat(amplitude * 0.50) + 0.0001)
            XCTAssertLessThanOrEqual(abs(profile.rotationRadians), CGFloat(rotationMax * 0.42) + 0.0001)
        }
    }
}
