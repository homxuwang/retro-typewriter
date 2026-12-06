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
    var moodLabel: String? = nil
    var weatherLabel: String? = nil
    var tags: [String] = []
    var decorations: [DecorationPlacementSnapshot] = []
}

struct RenderedPNGOutput: Sendable {
    let image: UIImage
    let pngData: Data
    let pixelSize: CGSize
}

struct RenderedPDFOutput: Sendable {
    let pdfData: Data
    let pageCount: Int
}

enum DocumentRenderError: Error, LocalizedError {
    case failedToEncodePNG
    case failedToRenderPDF

    var errorDescription: String? {
        switch self {
        case .failedToEncodePNG:
            return "Unable to encode exported image as PNG."
        case .failedToRenderPDF:
            return "Unable to generate PDF document."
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

    /// Standard A4 dimensions at 72 DPI (595.2 × 841.8 pt).
    static let a4PageRect = CGRect(x: 0, y: 0, width: 595.2, height: 841.8)

    static func renderOriginalRatioPNG(
        snapshot: ExportRenderSnapshot,
        exportScale: CGFloat = 3.0
    ) throws -> RenderedPNGOutput {
        try autoreleasepool {
            let contentWidth = logicalPaperWidth - horizontalPadding * 2.0
            let lineHeightStep = FontSchemeResolver.lineHeightStep(for: snapshot.fontScheme, scale: 1.0)

            let headerBlock = computeHeaderMetrics(for: snapshot)
            let bodyTopY = topPadding + headerBlock.totalHeight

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

                drawEditorialHeader(
                    snapshot: snapshot,
                    in: cgContext,
                    pageWidth: logicalPaperWidth,
                    horizontalPadding: horizontalPadding,
                    topY: topPadding
                )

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
                    drawFrameLines(
                        frame: frame,
                        in: cgContext,
                        originX: horizontalPadding,
                        topY: bodyTopY,
                        boxHeight: textHeight,
                        sourceNSString: snapshot.bodyText as NSString,
                        ink: snapshot.ink,
                        renderSeed: snapshot.renderSeed
                    )
                }

                StickerRenderer.drawDecorations(
                    snapshot.decorations,
                    pageIndex: 0,
                    in: cgContext,
                    canvasRect: pageRect
                )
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

    /// Renders multi-page A4 PDF preserving paper background, deterministic ink, and zero text clipping.
    static func renderA4PDF(snapshot: ExportRenderSnapshot) throws -> RenderedPDFOutput {
        try autoreleasepool {
            let pageRect = a4PageRect
            let paddingX: CGFloat = 54.0
            let paddingTop: CGFloat = 56.0
            let paddingBottom: CGFloat = 58.0
            let contentWidth = pageRect.width - paddingX * 2.0
            let lineHeightStep = FontSchemeResolver.lineHeightStep(for: snapshot.fontScheme, scale: 1.0)
            let headerMetrics = computeHeaderMetrics(for: snapshot)

            let bodyAttributed = InkRenderEngine.makeAttributedString(
                text: snapshot.bodyText,
                fontScheme: snapshot.fontScheme,
                inkTheme: snapshot.ink,
                scale: 1.0
            )
            let framesetter = CTFramesetterCreateWithAttributedString(bodyAttributed)
            let sourceNSString = snapshot.bodyText as NSString
            let totalUTF16Length = bodyAttributed.length

            let pdfMetaData: [String: Any] = [
                kCGPDFContextCreator as String: "Retro Typewriter",
                kCGPDFContextTitle as String: snapshot.title.isEmpty ? "Retro Typewriter Page" : snapshot.title
            ]
            let pdfFormat = UIGraphicsPDFRendererFormat()
            pdfFormat.documentInfo = pdfMetaData

            let pdfRenderer = UIGraphicsPDFRenderer(bounds: pageRect, format: pdfFormat)
            var renderedPageCount = 0

            let data = pdfRenderer.pdfData { pdfContext in
                var currentLocation = 0
                var pageIndex = 0

                repeat {
                    pdfContext.beginPage()
                    renderedPageCount += 1
                    let cgContext = pdfContext.cgContext
                    let isFirstPage = (pageIndex == 0)
                    let bodyTopY = isFirstPage ? (paddingTop + headerMetrics.totalHeight) : paddingTop
                    let availableHeight = max(120, pageRect.height - bodyTopY - paddingBottom)

                    PaperRenderer.drawPaperBackground(
                        in: cgContext,
                        rect: pageRect,
                        paper: snapshot.paper,
                        lineHeight: lineHeightStep,
                        topInset: bodyTopY,
                        leftMarginX: paddingX,
                        useDarkDeskAdaptation: false,
                        scale: 1.0
                    )

                    if isFirstPage {
                        drawEditorialHeader(
                            snapshot: snapshot,
                            in: cgContext,
                            pageWidth: pageRect.width,
                            horizontalPadding: paddingX,
                            topY: paddingTop
                        )
                    }

                    if currentLocation < totalUTF16Length {
                        let ctPath = CGPath(
                            rect: CGRect(x: 0, y: 0, width: contentWidth, height: availableHeight),
                            transform: nil
                        )
                        let frame = CTFramesetterCreateFrame(
                            framesetter,
                            CFRange(location: currentLocation, length: 0),
                            ctPath,
                            nil
                        )
                        drawFrameLines(
                            frame: frame,
                            in: cgContext,
                            originX: paddingX,
                            topY: bodyTopY,
                            boxHeight: availableHeight,
                            sourceNSString: sourceNSString,
                            ink: snapshot.ink,
                            renderSeed: snapshot.renderSeed
                        )

                        let visibleRange = CTFrameGetVisibleStringRange(frame)
                        let advance = max(1, visibleRange.length)
                        currentLocation += advance
                    } else {
                        currentLocation = totalUTF16Length
                    }

                    // Draw stickers placed on this page
                    StickerRenderer.drawDecorations(
                        snapshot.decorations,
                        pageIndex: pageIndex,
                        in: cgContext,
                        canvasRect: pageRect
                    )

                    // Subtle footer page number for multi-page documents
                    drawPageFooter(
                        pageNumber: pageIndex + 1,
                        in: cgContext,
                        pageRect: pageRect,
                        ink: snapshot.ink
                    )

                    pageIndex += 1
                } while currentLocation < totalUTF16Length && pageIndex < 80
            }

            guard !data.isEmpty, renderedPageCount > 0 else {
                throw DocumentRenderError.failedToRenderPDF
            }

            return RenderedPDFOutput(pdfData: data, pageCount: renderedPageCount)
        }
    }

    // MARK: - Private Shared Drawing Helpers

    private struct HeaderMetrics {
        let hasTitle: Bool
        let hasMetaRow: Bool
        let totalHeight: CGFloat
    }

    private static func computeHeaderMetrics(for snapshot: ExportRenderSnapshot) -> HeaderMetrics {
        let hasTitle = !snapshot.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasMeta = (snapshot.moodLabel != nil) || (snapshot.weatherLabel != nil) || !snapshot.tags.isEmpty
        let dateHeight: CGFloat = 22.0
        let titleHeight: CGFloat = hasTitle ? 34.0 : 8.0
        let metaHeight: CGFloat = hasMeta ? 22.0 : 4.0
        return HeaderMetrics(
            hasTitle: hasTitle,
            hasMetaRow: hasMeta,
            totalHeight: dateHeight + titleHeight + metaHeight
        )
    }

    private static func drawEditorialHeader(
        snapshot: ExportRenderSnapshot,
        in cgContext: CGContext,
        pageWidth: CGFloat,
        horizontalPadding: CGFloat,
        topY: CGFloat
    ) {
        drawDateStamp(
            date: snapshot.documentDate,
            in: cgContext,
            rightX: pageWidth - horizontalPadding,
            topY: topY - 10,
            ink: snapshot.ink
        )

        var cursorY = topY + 22.0
        let titleText = snapshot.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !titleText.isEmpty {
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
                baselineOrigin: CGPoint(x: horizontalPadding, y: cursorY + 14),
                utf16LineStart: 0,
                sourceNSString: titleText as NSString,
                inkTheme: snapshot.ink,
                renderSeed: snapshot.renderSeed ^ 0x7171_4455,
                scale: 1.0
            )
            cursorY += 32.0
        }

        // Optional journal mood / weather / tags metadata line
        var metaParts: [String] = []
        if let mood = snapshot.moodLabel, !mood.isEmpty { metaParts.append(mood) }
        if let weather = snapshot.weatherLabel, !weather.isEmpty { metaParts.append(weather) }
        if !snapshot.tags.isEmpty {
            metaParts.append(snapshot.tags.map { "#\($0)" }.joined(separator: " "))
        }
        if !metaParts.isEmpty {
            let metaString = metaParts.joined(separator: "  ·  ")
            let metaFont = UIFont.monospacedSystemFont(ofSize: 10.5, weight: .regular)
            let metaColor = UIColor(hex: snapshot.ink.hexColor).withAlphaComponent(0.62)
            let metaAttr = NSAttributedString(
                string: metaString,
                attributes: [.font: metaFont, .foregroundColor: metaColor]
            )
            metaAttr.draw(at: CGPoint(x: horizontalPadding, y: cursorY))
        }
    }

    private static func drawFrameLines(
        frame: CTFrame,
        in cgContext: CGContext,
        originX: CGFloat,
        topY: CGFloat,
        boxHeight: CGFloat,
        sourceNSString: NSString,
        ink: InkThemeManifest,
        renderSeed: UInt64
    ) {
        let lines = CTFrameGetLines(frame) as! [CTLine]
        var origins = [CGPoint](repeating: .zero, count: lines.count)
        CTFrameGetLineOrigins(frame, CFRange(location: 0, length: lines.count), &origins)

        for index in 0..<lines.count {
            let line = lines[index]
            let lineRange = CTLineGetStringRange(line)
            let baselineY = topY + (boxHeight - origins[index].y)
            let baselineOrigin = CGPoint(
                x: originX + origins[index].x,
                y: baselineY
            )

            InkRenderEngine.drawDeterministicLine(
                line,
                in: cgContext,
                baselineOrigin: baselineOrigin,
                utf16LineStart: lineRange.location,
                sourceNSString: sourceNSString,
                inkTheme: ink,
                renderSeed: renderSeed,
                scale: 1.0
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

    private static func drawPageFooter(
        pageNumber: Int,
        in context: CGContext,
        pageRect: CGRect,
        ink: InkThemeManifest
    ) {
        let label = "— \(pageNumber) —"
        let font = UIFont.monospacedSystemFont(ofSize: 9.5, weight: .regular)
        let color = UIColor(hex: ink.hexColor).withAlphaComponent(0.45)
        let attributed = NSAttributedString(
            string: label,
            attributes: [.font: font, .foregroundColor: color]
        )
        let size = attributed.size()
        attributed.draw(at: CGPoint(x: (pageRect.width - size.width) * 0.5, y: pageRect.height - 32))
    }
}
