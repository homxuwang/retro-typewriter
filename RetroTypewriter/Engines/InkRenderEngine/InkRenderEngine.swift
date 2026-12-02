import CoreGraphics
import CoreText
import UIKit

/// Shared typography and deterministic ink rendering engine used by both
/// the live editor overlay and offscreen `DocumentRenderEngine` exports.
enum InkRenderEngine {
    static func makeAttributedString(
        text: String,
        fontScheme: FontSchemeManifest,
        inkTheme: InkThemeManifest,
        foregroundColor: UIColor? = nil,
        scale: CGFloat = 1.0
    ) -> NSAttributedString {
        let font = FontSchemeResolver.resolveFont(for: fontScheme, scale: scale)
        let paragraph = FontSchemeResolver.paragraphStyle(for: fontScheme, scale: scale)
        let color = foregroundColor ?? UIColor(hex: inkTheme.hexColor)

        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .paragraphStyle: paragraph,
            .foregroundColor: color
        ]
        return NSAttributedString(string: text, attributes: attributes)
    }

    /// Draws a single `CTLine` into a UIKit Y-down `CGContext` with deterministic per-glyph
    /// ink opacity, baseline jitter, micro-rotation, and subtle ribbon-bleed impression.
    ///
    /// - Parameters:
    ///   - line: Core Text line shaped from the exact line substring.
    ///   - context: UIKit top-left origin (Y-down) `CGContext`.
    ///   - baselineOrigin: Line baseline origin in `context` coordinates.
    ///   - utf16LineStart: Starting UTF-16 offset of this line in the full document.
    ///   - sourceNSString: Full document `NSString` for stable scalar lookup.
    ///   - inkTheme: Active ink theme configuration.
    ///   - renderSeed: Persisted unsigned document render seed.
    ///   - scale: Rendering scale factor (`1.0` for live editor, higher for high-DPI export).
    ///   - excludedRange: Optional UTF-16 range (e.g. active IME `markedTextRange`) skipped by ink overlay.
    static func drawDeterministicLine(
        _ line: CTLine,
        in context: CGContext,
        baselineOrigin: CGPoint,
        utf16LineStart: Int,
        sourceNSString: NSString,
        inkTheme: InkThemeManifest,
        renderSeed: UInt64,
        scale: CGFloat = 1.0,
        excludedRange: NSRange? = nil
    ) {
        let baseColor = UIColor(hex: inkTheme.hexColor).cgColor
        guard let runs = CTLineGetGlyphRuns(line) as? [CTRun] else { return }

        for run in runs {
            let glyphCount = CTRunGetGlyphCount(run)
            guard glyphCount > 0 else { continue }

            let attributes = CTRunGetAttributes(run) as NSDictionary
            guard let fontAny = attributes[kCTFontAttributeName as String] else { continue }
            let runFont = fontAny as! CTFont
            let isColorGlyphFont = CTFontGetSymbolicTraits(runFont).contains(.traitColorGlyphs)

            var glyphs = [CGGlyph](repeating: 0, count: glyphCount)
            var positions = [CGPoint](repeating: .zero, count: glyphCount)
            var stringIndices = [CFIndex](repeating: 0, count: glyphCount)

            CTRunGetGlyphs(run, CFRange(location: 0, length: glyphCount), &glyphs)
            CTRunGetPositions(run, CFRange(location: 0, length: glyphCount), &positions)
            CTRunGetStringIndices(run, CFRange(location: 0, length: glyphCount), &stringIndices)

            for index in 0..<glyphCount {
                let localUTF16Index = stringIndices[index]
                let documentUTF16Index = utf16LineStart + localUTF16Index

                if let excluded = excludedRange,
                   excluded.length > 0,
                   NSLocationInRange(documentUTF16Index, excluded) {
                    continue
                }

                let scalarValue: UInt32
                if documentUTF16Index >= 0 && documentUTF16Index < sourceNSString.length {
                    scalarValue = UInt32(sourceNSString.character(at: documentUTF16Index))
                } else {
                    scalarValue = 0x20
                }

                // Skip invisible whitespace/control glyphs.
                if scalarValue == 0x20 || scalarValue == 0x0A || scalarValue == 0x0D || scalarValue == 0x09 {
                    continue
                }

                let profile = InkGlyphProfile.deterministic(
                    renderSeed: renderSeed,
                    utf16Offset: documentUTF16Index,
                    scalarValue: scalarValue,
                    minOpacity: inkTheme.minOpacity,
                    maxOpacity: inkTheme.maxOpacity,
                    verticalJitterAmplitude: inkTheme.verticalJitterAmplitude,
                    rotationJitterRadians: inkTheme.rotationJitterRadians,
                    doubleStrikeAlpha: inkTheme.doubleStrikeAlpha
                )

                let glyphX = baselineOrigin.x + positions[index].x
                let glyphY = baselineOrigin.y - positions[index].y

                if isColorGlyphFont {
                    context.saveGState()
                    context.translateBy(x: baselineOrigin.x, y: baselineOrigin.y)
                    context.scaleBy(x: 1, y: -1)
                    context.textMatrix = .identity
                    CTRunDraw(run, context, CFRange(location: index, length: 1))
                    context.restoreGState()
                    continue
                }

                var glyph = glyphs[index]
                var zeroPoint = CGPoint.zero

                // Pass 1: Subtle ribbon-fiber bleed micro-offset.
                if profile.doubleStrikeOpacity > 0.01 {
                    context.saveGState()
                    context.translateBy(
                        x: glyphX + profile.doubleStrikeOffsetX * scale,
                        y: glyphY + profile.doubleStrikeOffsetY * scale
                    )
                    context.scaleBy(x: 1, y: -1)
                    context.translateBy(x: 0, y: profile.baselineOffsetY * scale)
                    context.rotate(by: profile.rotationRadians)
                    context.textMatrix = .identity
                    context.setFillColor(baseColor)
                    context.setAlpha(profile.doubleStrikeOpacity)
                    CTFontDrawGlyphs(runFont, &glyph, &zeroPoint, 1, context)
                    context.restoreGState()
                }

                // Pass 2: Primary deterministic ink strike.
                context.saveGState()
                context.translateBy(x: glyphX, y: glyphY)
                context.scaleBy(x: 1, y: -1)
                context.translateBy(x: 0, y: profile.baselineOffsetY * scale)
                context.rotate(by: profile.rotationRadians)
                context.textMatrix = .identity
                context.setFillColor(baseColor)
                context.setAlpha(profile.opacity)
                CTFontDrawGlyphs(runFont, &glyph, &zeroPoint, 1, context)
                context.restoreGState()
            }
        }
    }
}
