import CoreGraphics
import CoreText
import Foundation
import UIKit

enum ImageExportEncoding: String, CaseIterable, Sendable {
    case png
    case jpeg
}

struct LetterExportSnapshot: Sendable {
    let title: String
    let bodyText: String
    let documentDate: Date
    let renderSeed: UInt64
    let recipient: String
    let sender: String
    let signature: String
    let paper: PaperThemeManifest
    let ink: InkThemeManifest
    let fontScheme: FontSchemeManifest
    var decorations: [DecorationPlacementSnapshot] = []
}

struct PostcardExportSnapshot: Sendable {
    let title: String
    let bodyText: String
    let documentDate: Date
    let renderSeed: UInt64
    let locationText: String
    let recipient: String
    let addressText: String
    let frontImage: UIImage?
    let filterID: String
    let template: PostcardTemplateManifest
    let paper: PaperThemeManifest
    let ink: InkThemeManifest
    let fontScheme: FontSchemeManifest
    let stamp: StampManifest
    let postmark: PostmarkManifest
    var decorations: [DecorationPlacementSnapshot] = []
}

struct RenderedImageOutput: Sendable {
    let image: UIImage
    let data: Data
    let encoding: ImageExportEncoding
    let pixelSize: CGSize
}

/// Offscreen Core Graphics + Core Text renderer for 4:5 social cards, full vintage Letters,
/// and double-sided Postcards (Front, Back, Combined Front+Back, and Dual-Page PDF).
enum CorrespondenceRenderEngine {
    static let postcardLogicalSize = CGSize(width: 600, height: 400) // Classic 3:2 ratio

    // MARK: - 4:5 Social Share Card (1200 × 1500 px)

    static func renderSocial4x5(
        snapshot: ExportRenderSnapshot,
        encoding: ImageExportEncoding = .png
    ) throws -> RenderedImageOutput {
        try autoreleasepool {
            let pageOutput = try DocumentRenderEngine.renderOriginalRatioPNG(snapshot: snapshot, exportScale: 3.0)
            let canvasSize = CGSize(width: 1200, height: 1500)
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1.0
            format.opaque = true

            let renderer = UIGraphicsImageRenderer(size: canvasSize, format: format)
            let image = renderer.image { ctx in
                let cg = ctx.cgContext
                // Warm cream editorial desk mat
                cg.setFillColor(UIColor(hex: "#F6F0E6").cgColor)
                cg.fill(CGRect(origin: .zero, size: canvasSize))

                let maxCardRect = CGRect(x: 96, y: 110, width: canvasSize.width - 192, height: canvasSize.height - 220)
                let srcSize = pageOutput.image.size
                let scale = min(maxCardRect.width / max(1, srcSize.width), maxCardRect.height / max(1, srcSize.height))
                let drawSize = CGSize(width: srcSize.width * scale, height: srcSize.height * scale)
                let drawRect = CGRect(
                    x: maxCardRect.midX - drawSize.width * 0.5,
                    y: maxCardRect.midY - drawSize.height * 0.5,
                    width: drawSize.width,
                    height: drawSize.height
                )

                cg.saveGState()
                cg.setShadow(
                    offset: CGSize(width: 0, height: 18),
                    blur: 36,
                    color: UIColor(hex: "#302D29").withAlphaComponent(0.16).cgColor
                )
                UIBezierPath(roundedRect: drawRect, cornerRadius: 8).fill()
                cg.restoreGState()

                cg.saveGState()
                UIBezierPath(roundedRect: drawRect, cornerRadius: 8).addClip()
                pageOutput.image.draw(in: drawRect)
                cg.restoreGState()
            }

            return try encode(image: image, encoding: encoding)
        }
    }

    // MARK: - Letter Rendering (Original PNG/JPEG, 4:5 Social, Multi-Page A4 PDF)

    static func composeLetterBodyText(from snapshot: LetterExportSnapshot) -> String {
        var blocks: [String] = []
        let recipient = snapshot.recipient.trimmingCharacters(in: .whitespacesAndNewlines)
        if !recipient.isEmpty {
            blocks.append(recipient)
        }
        let body = snapshot.bodyText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !body.isEmpty {
            blocks.append(body)
        }
        var closingLines: [String] = []
        let sig = snapshot.signature.trimmingCharacters(in: .whitespacesAndNewlines)
        let sender = snapshot.sender.trimmingCharacters(in: .whitespacesAndNewlines)
        if !sig.isEmpty { closingLines.append(sig) }
        if !sender.isEmpty { closingLines.append(sender) }
        if !closingLines.isEmpty {
            blocks.append(closingLines.joined(separator: "\n"))
        }
        return blocks.joined(separator: "\n\n")
    }

    static func renderLetterImage(
        snapshot: LetterExportSnapshot,
        aspectRatio: ExportAspectRatio = .original,
        encoding: ImageExportEncoding = .png
    ) throws -> RenderedImageOutput {
        let unifiedSnapshot = ExportRenderSnapshot(
            title: snapshot.title,
            bodyText: composeLetterBodyText(from: snapshot),
            documentDate: snapshot.documentDate,
            renderSeed: snapshot.renderSeed,
            paper: snapshot.paper,
            ink: snapshot.ink,
            fontScheme: snapshot.fontScheme,
            decorations: snapshot.decorations
        )

        if aspectRatio == .portrait4x5 {
            return try renderSocial4x5(snapshot: unifiedSnapshot, encoding: encoding)
        }
        let pngOut = try DocumentRenderEngine.renderOriginalRatioPNG(snapshot: unifiedSnapshot, exportScale: 3.0)
        return try encode(image: pngOut.image, encoding: encoding)
    }

    static func renderLetterA4PDF(snapshot: LetterExportSnapshot) throws -> RenderedPDFOutput {
        let unifiedSnapshot = ExportRenderSnapshot(
            title: snapshot.title,
            bodyText: composeLetterBodyText(from: snapshot),
            documentDate: snapshot.documentDate,
            renderSeed: snapshot.renderSeed,
            paper: snapshot.paper,
            ink: snapshot.ink,
            fontScheme: snapshot.fontScheme,
            decorations: snapshot.decorations
        )
        return try DocumentRenderEngine.renderA4PDF(snapshot: unifiedSnapshot)
    }

    // MARK: - Postcard Front, Back, Combined Front+Back & Dual-Page PDF

    static func renderPostcardFront(
        snapshot: PostcardExportSnapshot,
        scale: CGFloat = 3.0,
        encoding: ImageExportEncoding = .png
    ) throws -> RenderedImageOutput {
        try autoreleasepool {
            let size = postcardLogicalSize
            let format = UIGraphicsImageRendererFormat()
            format.scale = scale
            format.opaque = true

            let renderer = UIGraphicsImageRenderer(size: size, format: format)
            let image = renderer.image { ctx in
                drawPostcardFront(snapshot: snapshot, in: ctx.cgContext, rect: CGRect(origin: .zero, size: size))
            }
            return try encode(image: image, encoding: encoding)
        }
    }

    static func renderPostcardBack(
        snapshot: PostcardExportSnapshot,
        scale: CGFloat = 3.0,
        encoding: ImageExportEncoding = .png
    ) throws -> RenderedImageOutput {
        try autoreleasepool {
            let size = postcardLogicalSize
            let format = UIGraphicsImageRendererFormat()
            format.scale = scale
            format.opaque = true

            let renderer = UIGraphicsImageRenderer(size: size, format: format)
            let image = renderer.image { ctx in
                drawPostcardBack(snapshot: snapshot, in: ctx.cgContext, rect: CGRect(origin: .zero, size: size))
            }
            return try encode(image: image, encoding: encoding)
        }
    }

    static func renderPostcardCombined(
        snapshot: PostcardExportSnapshot,
        encoding: ImageExportEncoding = .png
    ) throws -> RenderedImageOutput {
        try autoreleasepool {
            let front = try renderPostcardFront(snapshot: snapshot, scale: 3.0, encoding: .png).image
            let back = try renderPostcardBack(snapshot: snapshot, scale: 3.0, encoding: .png).image

            let canvasSize = CGSize(width: 1800, height: 2560)
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1.0
            format.opaque = true

            let renderer = UIGraphicsImageRenderer(size: canvasSize, format: format)
            let image = renderer.image { ctx in
                let cg = ctx.cgContext
                cg.setFillColor(UIColor(hex: "#F6F0E6").cgColor)
                cg.fill(CGRect(origin: .zero, size: canvasSize))

                let cardWidth: CGFloat = 1560
                let cardHeight: CGFloat = 1040
                let leftX: CGFloat = (canvasSize.width - cardWidth) * 0.5

                let frontRect = CGRect(x: leftX, y: 180, width: cardWidth, height: cardHeight)
                let backRect = CGRect(x: leftX, y: 1340, width: cardWidth, height: cardHeight)

                for (cardImg, rect) in [(front, frontRect), (back, backRect)] {
                    cg.saveGState()
                    cg.setShadow(
                        offset: CGSize(width: 0, height: 18),
                        blur: 32,
                        color: UIColor(hex: "#302D29").withAlphaComponent(0.16).cgColor
                    )
                    UIBezierPath(roundedRect: rect, cornerRadius: 8).fill()
                    cg.restoreGState()

                    cg.saveGState()
                    UIBezierPath(roundedRect: rect, cornerRadius: 8).addClip()
                    cardImg.draw(in: rect)
                    cg.restoreGState()
                }
            }
            return try encode(image: image, encoding: encoding)
        }
    }

    static func renderPostcardDualPagePDF(snapshot: PostcardExportSnapshot) throws -> RenderedPDFOutput {
        try autoreleasepool {
            let pageRect = CGRect(origin: .zero, size: postcardLogicalSize)
            let pdfFormat = UIGraphicsPDFRendererFormat()
            pdfFormat.documentInfo = [
                kCGPDFContextCreator as String: "Retro Typewriter",
                kCGPDFContextTitle as String: snapshot.title.isEmpty ? "Retro Postcard" : snapshot.title
            ]
            let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: pdfFormat)
            let data = renderer.pdfData { pdfCtx in
                pdfCtx.beginPage()
                drawPostcardFront(snapshot: snapshot, in: pdfCtx.cgContext, rect: pageRect)

                pdfCtx.beginPage()
                drawPostcardBack(snapshot: snapshot, in: pdfCtx.cgContext, rect: pageRect)
            }
            guard !data.isEmpty else { throw DocumentRenderError.failedToRenderPDF }
            return RenderedPDFOutput(pdfData: data, pageCount: 2)
        }
    }

    // MARK: - Shared Postcard Front & Back Drawing

    static func drawPostcardFront(
        snapshot: PostcardExportSnapshot,
        in context: CGContext,
        rect: CGRect
    ) {
        let template = snapshot.template
        let cardBG = UIColor(hex: template.cardBackgroundHex)
        let captionColor = UIColor(hex: template.captionColorHex)
        let borderAccent = UIColor(hex: template.accentBorderHex)

        context.saveGState()
        context.setFillColor(cardBG.cgColor)
        context.fill(rect)

        let photoRect: CGRect
        switch template.layoutStyle {
        case .classicBorder:
            photoRect = rect.insetBy(dx: 16, dy: 16)
        case .polaroidCaption:
            photoRect = CGRect(x: 20, y: 20, width: rect.width - 40, height: rect.height - 86)
        case .botanicalDoubleFrame:
            context.setStrokeColor(borderAccent.withAlphaComponent(0.75).cgColor)
            context.setLineWidth(1.2)
            context.stroke(rect.insetBy(dx: 10, dy: 10))
            context.setLineWidth(0.6)
            context.stroke(rect.insetBy(dx: 14, dy: 14))
            photoRect = CGRect(x: 28, y: 26, width: rect.width - 56, height: rect.height - 90)
        case .minimalGallery:
            photoRect = CGRect(x: 42, y: 32, width: rect.width - 84, height: rect.height - 102)
        case .vintageFilm:
            photoRect = CGRect(x: 22, y: 24, width: rect.width - 44, height: rect.height - 84)
        }

        // Photo fill (aspect-fill cropped cleanly to photoRect)
        context.saveGState()
        context.clip(to: photoRect)
        if let rawImage = snapshot.frontImage {
            let filtered = VintagePhotoFilter.apply(filterID: snapshot.filterID, to: rawImage)
            let imgSize = filtered.size
            let aspectScale = max(photoRect.width / max(1, imgSize.width), photoRect.height / max(1, imgSize.height))
            let drawW = imgSize.width * aspectScale
            let drawH = imgSize.height * aspectScale
            let drawRect = CGRect(
                x: photoRect.midX - drawW * 0.5,
                y: photoRect.midY - drawH * 0.5,
                width: drawW,
                height: drawH
            )
            UIGraphicsPushContext(context)
            filtered.draw(in: drawRect)
            UIGraphicsPopContext()
        } else {
            // Warm editorial photo placeholder gradient when user hasn't picked a photo yet
            let gradColors = [UIColor(hex: "#E6DAC8").cgColor, UIColor(hex: "#D5C5AE").cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: gradColors, locations: [0, 1]) {
                context.drawLinearGradient(grad, start: CGPoint(x: photoRect.minX, y: photoRect.minY), end: CGPoint(x: photoRect.maxX, y: photoRect.maxY), options: [])
            }
        }
        context.restoreGState()

        // Caption strip (Title, Location, Date)
        let title = snapshot.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let location = snapshot.locationText.trimmingCharacters(in: .whitespacesAndNewlines)
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM dd, yyyy"
        let dateString = formatter.string(from: snapshot.documentDate).uppercased()

        UIGraphicsPushContext(context)
        if template.layoutStyle == .classicBorder {
            // Crisp warm paper caption badge at bottom-right corner over photo
            let overlayParts = [title, location, dateString].filter { !$0.isEmpty }
            if !overlayParts.isEmpty {
                let badgeText = overlayParts.joined(separator: "  ·  ")
                let font = UIFont.monospacedSystemFont(ofSize: 10.5, weight: .medium)
                let attr = NSAttributedString(string: badgeText, attributes: [.font: font, .foregroundColor: UIColor(hex: "#302D29")])
                let textSize = attr.size()
                let badgeRect = CGRect(
                    x: photoRect.maxX - textSize.width - 26,
                    y: photoRect.maxY - textSize.height - 20,
                    width: textSize.width + 18,
                    height: textSize.height + 10
                )
                UIColor(hex: "#FFF9EE").withAlphaComponent(0.90).setFill()
                UIBezierPath(roundedRect: badgeRect, cornerRadius: 3).fill()
                attr.draw(at: CGPoint(x: badgeRect.minX + 9, y: badgeRect.minY + 5))
            }
        } else {
            // Editorial footer below photo
            let footerTopY = photoRect.maxY + 14
            if !title.isEmpty {
                let titleFont = UIFont(name: "Georgia", size: 17) ?? UIFont.systemFont(ofSize: 17, weight: .medium)
                let titleAttr = NSAttributedString(string: title, attributes: [.font: titleFont, .foregroundColor: captionColor])
                titleAttr.draw(at: CGPoint(x: photoRect.minX, y: footerTopY))
            }
            let metaLine = [location, dateString].filter { !$0.isEmpty }.joined(separator: "  ·  ")
            let metaFont = UIFont.monospacedSystemFont(ofSize: 10.5, weight: .regular)
            let metaAttr = NSAttributedString(string: metaLine, attributes: [.font: metaFont, .foregroundColor: captionColor.withAlphaComponent(0.70)])
            let metaSize = metaAttr.size()
            metaAttr.draw(at: CGPoint(x: photoRect.maxX - metaSize.width, y: footerTopY + 5))
        }
        UIGraphicsPopContext()

        StickerRenderer.drawDecorations(
            snapshot.decorations,
            pageIndex: 0,
            in: context,
            canvasRect: rect
        )

        context.restoreGState()
    }

    static func drawPostcardBack(
        snapshot: PostcardExportSnapshot,
        in context: CGContext,
        rect: CGRect
    ) {
        context.saveGState()

        // Vintage cream postcard cardstock background
        PaperRenderer.drawPaperBackground(
            in: context,
            rect: rect,
            paper: snapshot.paper,
            lineHeight: 22,
            topInset: 28,
            leftMarginX: 28,
            useDarkDeskAdaptation: false,
            scale: 1.0
        )

        // Subtle outer border hairline
        context.setStrokeColor(UIColor(hex: "#D6C9B4").withAlphaComponent(0.75).cgColor)
        context.setLineWidth(1.0)
        context.stroke(rect.insetBy(dx: 10, dy: 10))

        // Vertical center divider separating message (left 54%) from address/stamp (right 46%)
        let dividerX = rect.width * 0.54
        context.setStrokeColor(UIColor(hex: "#C8BBA5").cgColor)
        context.setLineWidth(0.9)
        context.move(to: CGPoint(x: dividerX, y: 26))
        context.addLine(to: CGPoint(x: dividerX, y: rect.height - 26))
        context.strokePath()

        // "POST CARD" vintage top heading centered over divider
        UIGraphicsPushContext(context)
        let headerFont = UIFont.monospacedSystemFont(ofSize: 9.5, weight: .semibold)
        let headerAttr = NSAttributedString(
            string: "POST CARD",
            attributes: [.font: headerFont, .foregroundColor: UIColor(hex: "#8B8075"), .kern: 3.0]
        )
        let headerSize = headerAttr.size()
        headerAttr.draw(at: CGPoint(x: dividerX - headerSize.width * 0.5, y: 14))
        UIGraphicsPopContext()

        // LEFT COLUMN: Deterministic-ink typewriter message
        let messageRect = CGRect(x: 28, y: 42, width: dividerX - 46, height: rect.height - 72)
        if !snapshot.bodyText.isEmpty {
            let scaledFont = FontSchemeManifest(
                id: snapshot.fontScheme.id,
                type: snapshot.fontScheme.type,
                localizedNameKey: snapshot.fontScheme.localizedNameKey,
                version: snapshot.fontScheme.version,
                author: snapshot.fontScheme.author,
                license: snapshot.fontScheme.license,
                isFree: snapshot.fontScheme.isFree,
                isPro: snapshot.fontScheme.isPro,
                minSchemaVersion: snapshot.fontScheme.minSchemaVersion,
                primaryLatinPostScriptName: snapshot.fontScheme.primaryLatinPostScriptName,
                fallbackLatinPostScriptName: snapshot.fontScheme.fallbackLatinPostScriptName,
                cjkFallbackPostScriptNames: snapshot.fontScheme.cjkFallbackPostScriptNames,
                defaultPointSize: 13.5,
                lineSpacing: 7.0
            )
            let attr = InkRenderEngine.makeAttributedString(
                text: snapshot.bodyText,
                fontScheme: scaledFont,
                inkTheme: snapshot.ink
            )
            let framesetter = CTFramesetterCreateWithAttributedString(attr)
            let path = CGPath(rect: CGRect(x: 0, y: 0, width: messageRect.width, height: messageRect.height), transform: nil)
            let frame = CTFramesetterCreateFrame(framesetter, CFRange(location: 0, length: attr.length), path, nil)
            let lines = CTFrameGetLines(frame) as! [CTLine]
            var origins = [CGPoint](repeating: .zero, count: lines.count)
            CTFrameGetLineOrigins(frame, CFRange(location: 0, length: lines.count), &origins)

            let sourceNSString = snapshot.bodyText as NSString
            for idx in 0..<lines.count {
                let line = lines[idx]
                let lineRange = CTLineGetStringRange(line)
                let baselineY = messageRect.minY + (messageRect.height - origins[idx].y)
                InkRenderEngine.drawDeterministicLine(
                    line,
                    in: context,
                    baselineOrigin: CGPoint(x: messageRect.minX + origins[idx].x, y: baselineY),
                    utf16LineStart: lineRange.location,
                    sourceNSString: sourceNSString,
                    inkTheme: snapshot.ink,
                    renderSeed: snapshot.renderSeed,
                    scale: 1.0
                )
            }
        }

        // RIGHT COLUMN TOP: Stamp + Dynamic Date Postmark
        let stampRect = CGRect(x: rect.width - 96, y: 30, width: 66, height: 82)
        StationeryRenderer.drawStamp(snapshot.stamp, in: context, rect: stampRect)

        let postmarkRect = CGRect(x: dividerX + 16, y: 48, width: 142, height: 64)
        StationeryRenderer.drawPostmark(
            snapshot.postmark,
            date: snapshot.documentDate,
            location: snapshot.locationText,
            in: context,
            rect: postmarkRect
        )

        // RIGHT COLUMN BOTTOM: Recipient & Address Ruled Lines
        let rightLeftX = dividerX + 24
        let rightWidth = rect.width - rightLeftX - 28
        let firstLineY: CGFloat = 196
        let lineSpacing: CGFloat = 38

        context.setStrokeColor(UIColor(hex: "#CFC2AC").cgColor)
        context.setLineWidth(0.85)
        for row in 0..<4 {
            let y = firstLineY + CGFloat(row) * lineSpacing
            context.move(to: CGPoint(x: rightLeftX, y: y))
            context.addLine(to: CGPoint(x: rightLeftX + rightWidth, y: y))
        }
        context.strokePath()

        UIGraphicsPushContext(context)
        let inkUIColor = UIColor(hex: snapshot.ink.hexColor)
        let recipientFont = FontSchemeResolver.resolveFont(for: snapshot.fontScheme, scale: 0.86)
        let recipient = snapshot.recipient.trimmingCharacters(in: .whitespacesAndNewlines)
        if !recipient.isEmpty {
            let attr = NSAttributedString(
                string: "To: \(recipient)",
                attributes: [.font: recipientFont, .foregroundColor: inkUIColor]
            )
            attr.draw(in: CGRect(x: rightLeftX + 2, y: firstLineY - 24, width: rightWidth - 4, height: 24))
        }

        let addressLines = snapshot.addressText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        let addressFont = FontSchemeResolver.resolveFont(for: snapshot.fontScheme, scale: 0.78)
        for (idx, lineText) in addressLines.prefix(3).enumerated() {
            let attr = NSAttributedString(
                string: lineText,
                attributes: [.font: addressFont, .foregroundColor: inkUIColor.withAlphaComponent(0.88)]
            )
            let y = firstLineY + CGFloat(idx + 1) * lineSpacing - 22
            attr.draw(in: CGRect(x: rightLeftX + 2, y: y, width: rightWidth - 4, height: 22))
        }
        UIGraphicsPopContext()

        StickerRenderer.drawDecorations(
            snapshot.decorations,
            pageIndex: 1,
            in: context,
            canvasRect: rect
        )

        context.restoreGState()
    }

    // MARK: - Encoding Helper

    private static func encode(image: UIImage, encoding: ImageExportEncoding) throws -> RenderedImageOutput {
        let data: Data?
        switch encoding {
        case .png:
            data = image.pngData()
        case .jpeg:
            data = image.jpegData(compressionQuality: 0.92)
        }
        guard let data else { throw DocumentRenderError.failedToEncodePNG }
        return RenderedImageOutput(
            image: image,
            data: data,
            encoding: encoding,
            pixelSize: CGSize(
                width: image.size.width * image.scale,
                height: image.size.height * image.scale
            )
        )
    }
}
