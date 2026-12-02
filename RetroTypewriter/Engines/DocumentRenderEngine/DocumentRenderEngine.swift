import CoreGraphics
import CoreText
import Foundation
import UIKit

struct ExportRenderSnapshot: Sendable {
    let title: String
    let bodyText: String
    let documentDate: Date
    let renderSeed: UInt64
    let paper: PaperThemeManifest
    let ink: InkThemeManifest
    let fontScheme: FontSchemeManifest
}

struct RenderedPNGOutput: Sendable {
    let image: UIImage
    let pngData: Data
    let pixelSize: CGSize
}

enum DocumentRenderError: Error, LocalizedError {
    case failedToEncodePNG

    var errorDescription: String? {
        switch self {
        case .failedToEncodePNG:
            return "Unable to encode exported image as PNG."
        }
    }
}

/// Offscreen Core Graphics + Core Text document renderer.
/// Shares exact paper, font cascade, and deterministic ink logic with the live editor.
/// Never relies on screen captures; always renders clean, button-free, unclipped pages.
enum DocumentRenderEngine {
    /// Base logical paper width in points (scaled up at export time for crisp retina output).
    static let logicalPaperWidth: CGFloat = 420.0
    static let minimumLogicalPaperHeight: CGFloat = 560.0
    static let maximumExportPixelHeight: CGFloat = 5_400.0
    static let horizontalPadding: CGFloat = 34.0
    static let topPadding: CGFloat = 42.0
    static let bottomPadding: CGFloat = 48.0

    static func renderOriginalRatioPNG(
        snapshot: ExportRenderSnapshot,
        exportScale: CGFloat = 3.0
    ) throws -> RenderedPNGOutput {
        try autoreleasepool {
            let contentWidth = logicalPaperWidth - horizontalPadding * 2.0
            let lineHeightStep = FontSchemeResolver.lineHeightStep(for: snapshot.fontScheme, scale: 1.0)

            let dateLineHeight: CGFloat = 22.0
            let titleText = snapshot.title.trimmingCharacters(in: .whitespacesAndNewlines)
            let hasTitle = !titleText.isEmpty
            let titleBlockHeight: CGFloat = hasTitle ? 36.0 : 12.0
            let bodyTopY = topPadding + dateLineHeight + titleBlockHeight

            let bodyAttributed = InkRenderEngine.makeAttributedString(
                text: snapshot.bodyText,
                fontScheme: snapshot.fontScheme,
                inkTheme: snapshot.ink,
                scale: 1.0
            )
            let framesetter = CTFramesetterCreateWithAttributedString(bodyAttributed)
            let suggestedBodySize = CTFramesetterSuggestFrameSizeWithConstraints(
                framesetter,
                CFRange(location: 0, length: bodyAttributed.length),
                nil,
                CGSize(width: contentWidth, height: CGFloat.greatestFiniteMagnitude),
                nil
            )

            let rawLogicalHeight = max(
                minimumLogicalPaperHeight,
                ceil(bodyTopY + suggestedBodySize.height + bottomPadding)
            )
            let effectiveScale = min(exportScale, maximumExportPixelHeight / rawLogicalHeight)
            let safeScale = max(1.0, effectiveScale)
            let logicalSize = CGSize(width: logicalPaperWidth, height: rawLogicalHeight)

            let format = UIGraphicsImageRendererFormat()
            format.scale = safeScale
            format.opaque = true

            let renderer = UIGraphicsImageRenderer(size: logicalSize, format: format)
            let image = renderer.image { rendererContext in
                let cgContext = rendererContext.cgContext
                let pageRect = CGRect(origin: .zero, size: logicalSize)

                // Always render authentic daylight paper tone for exports (never darkened by UI Dark Mode).
                PaperRenderer.drawPaperBackground(
                    in: cgContext,
                    rect: pageRect,
                    paper: snapshot.paper,
                    lineHeight: lineHeightStep,
                    topInset: bodyTopY,
                    leftMarginX: horizontalPadding,
                    useDarkDeskAdaptation: false,
                    scale: 1.0
                )

                // Subtle editorial date stamp at top-right.
                drawDateStamp(
                    date: snapshot.documentDate,
                    in: cgContext,
                    rightX: logicalPaperWidth - horizontalPadding,
                    topY: topPadding - 10,
                    ink: snapshot.ink
                )

                // Optional title rendered with deterministic ink.
                if hasTitle {
                    let titleFont = UIFont(
                        descriptor: FontSchemeResolver.resolveFont(for: snapshot.fontScheme, scale: 1.15).fontDescriptor,
                        size: CGFloat(snapshot.fontScheme.defaultPointSize) * 1.15
                    )
                    let titleAttr = NSAttributedString(
                        string: titleText,
                        attributes: [
                            .font: titleFont,
                            .foregroundColor: UIColor(hex: snapshot.ink.hexColor)
                        ]
                    )
                    let titleLine = CTLineCreateWithAttributedString(titleAttr)
                    InkRenderEngine.drawDeterministicLine(
                        titleLine,
                        in: cgContext,
                        baselineOrigin: CGPoint(x: horizontalPadding, y: topPadding + dateLineHeight + 16),
                        utf16LineStart: 0,
                        sourceNSString: titleText as NSString,
                        inkTheme: snapshot.ink,
                        renderSeed: snapshot.renderSeed ^ 0x7171_4455,
                        scale: 1.0
                    )
                }

                // Body text laid out by Core Text and drawn line-by-line with deterministic ink.
                if !snapshot.bodyText.isEmpty {
                    let textHeight = max(100, rawLogicalHeight - bodyTopY - bottomPadding + 16)
                    let ctPath = CGPath(
                        rect: CGRect(x: 0, y: 0, width: contentWidth, height: textHeight),
                        transform: nil
                    )
                    let frame = CTFramesetterCreateFrame(
                        framesetter,
                        CFRange(location: 0, length: bodyAttributed.length),
                        ctPath,
                        nil
                    )
                    let lines = CTFrameGetLines(frame) as! [CTLine]
                    var origins = [CGPoint](repeating: .zero, count: lines.count)
                    CTFrameGetLineOrigins(frame, CFRange(location: 0, length: lines.count), &origins)

                    let sourceNSString = snapshot.bodyText as NSString
                    for index in 0..<lines.count {
                        let line = lines[index]
                        let lineRange = CTLineGetStringRange(line)
                        // Convert Core Text Y-up origin inside textHeight box to UIKit Y-down coordinate.
                        let baselineY = bodyTopY + (textHeight - origins[index].y)
                        let baselineOrigin = CGPoint(
                            x: horizontalPadding + origins[index].x,
                            y: baselineY
                        )

                        InkRenderEngine.drawDeterministicLine(
                            line,
                            in: cgContext,
                            baselineOrigin: baselineOrigin,
                            utf16LineStart: lineRange.location,
                            sourceNSString: sourceNSString,
                            inkTheme: snapshot.ink,
                            renderSeed: snapshot.renderSeed,
                            scale: 1.0
                        )
                    }
                }
            }

            guard let pngData = image.pngData() else {
                throw DocumentRenderError.failedToEncodePNG
            }

            return RenderedPNGOutput(
                image: image,
                pngData: pngData,
                pixelSize: CGSize(
                    width: logicalSize.width * safeScale,
                    height: logicalSize.height * safeScale
                )
            )
        }
    }

    private static func drawDateStamp(
        date: Date,
        in context: CGContext,
        rightX: CGFloat,
        topY: CGFloat,
        ink: InkThemeManifest
    ) {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM dd, yyyy"
        let stamp = formatter.string(from: date).uppercased()

        let font = UIFont.monospacedSystemFont(ofSize: 10.5, weight: .regular)
        let color = UIColor(hex: ink.hexColor).withAlphaComponent(0.58)
        let attributed = NSAttributedString(
            string: stamp,
            attributes: [.font: font, .foregroundColor: color, .kern: 1.2]
        )
        let size = attributed.size()
        let drawPoint = CGPoint(x: rightX - size.width, y: topY)
        attributed.draw(at: drawPoint)
    }
}
