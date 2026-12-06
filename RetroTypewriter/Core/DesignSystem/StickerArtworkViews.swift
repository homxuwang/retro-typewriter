import CoreGraphics
import SwiftUI
import UIKit

/// Sendable value snapshot of `DecorationPlacement` shared across live SwiftUI overlays
/// and offscreen Core Graphics export engines (`DocumentRenderEngine` & `CorrespondenceRenderEngine`).
struct DecorationPlacementSnapshot: Identifiable, Equatable, Sendable {
    let id: UUID
    let assetID: String
    let pageIndex: Int
    let normalizedX: Double
    let normalizedY: Double
    let scale: Double
    let rotation: Double
    let zIndex: Int

    init(
        id: UUID = UUID(),
        assetID: String,
        pageIndex: Int = 0,
        normalizedX: Double,
        normalizedY: Double,
        scale: Double = 1.0,
        rotation: Double = 0.0,
        zIndex: Int = 0
    ) {
        self.id = id
        self.assetID = assetID
        self.pageIndex = pageIndex
        self.normalizedX = Self.clampCoordinate(normalizedX)
        self.normalizedY = Self.clampCoordinate(normalizedY)
        self.scale = Self.clampScale(scale)
        self.rotation = rotation
        self.zIndex = zIndex
    }

    init(placement: DecorationPlacement) {
        self.init(
            id: placement.id,
            assetID: placement.assetID,
            pageIndex: placement.pageIndex,
            normalizedX: placement.normalizedX,
            normalizedY: placement.normalizedY,
            scale: placement.scale,
            rotation: placement.rotation,
            zIndex: placement.zIndex
        )
    }

    static func clampCoordinate(_ value: Double) -> Double {
        min(0.94, max(0.06, value))
    }

    static func clampScale(_ value: Double) -> Double {
        min(2.0, max(0.55, value))
    }
}

/// Core Graphics renderer for all 12 original vintage stationery stickers.
/// Shared by both live SwiftUI `Canvas` views and offscreen PNG/JPEG/PDF export engines.
enum StickerRenderer {
    static let referenceCanvasWidth: CGFloat = 420.0

    static func drawDecorations(
        _ placements: [DecorationPlacementSnapshot],
        pageIndex: Int,
        in context: CGContext,
        canvasRect: CGRect,
        catalog: ThemeCatalog = .shared
    ) {
        let filtered = placements
            .filter { $0.pageIndex == pageIndex }
            .sorted { $0.zIndex < $1.zIndex }
        guard !filtered.isEmpty else { return }

        let proportionalScale = max(0.4, canvasRect.width / referenceCanvasWidth)

        for placement in filtered {
            let manifest = catalog.sticker(id: placement.assetID)
            let centerX = canvasRect.minX + CGFloat(placement.normalizedX) * canvasRect.width
            let centerY = canvasRect.minY + CGFloat(placement.normalizedY) * canvasRect.height
            let drawW = CGFloat(manifest.baseWidth) * CGFloat(placement.scale) * proportionalScale
            let drawH = CGFloat(manifest.baseHeight) * CGFloat(placement.scale) * proportionalScale
            let localRect = CGRect(x: -drawW * 0.5, y: -drawH * 0.5, width: drawW, height: drawH)

            context.saveGState()
            context.translateBy(x: centerX, y: centerY)
            context.rotate(by: CGFloat(placement.rotation))
            drawSticker(manifest, in: context, rect: localRect)
            context.restoreGState()
        }
    }

    static func drawSticker(
        _ manifest: StickerManifest,
        in context: CGContext,
        rect: CGRect
    ) {
        let primary = UIColor(hex: manifest.primaryHex)
        let accent = UIColor(hex: manifest.accentHex)

        context.saveGState()
        switch manifest.artwork {
        case .tapeCream:
            drawWashiTape(in: context, rect: rect, fill: primary, accent: accent, pattern: .fibers)
        case .tapeSage:
            drawWashiTape(in: context, rect: rect, fill: primary, accent: accent, pattern: .botanicalDots)
        case .tapeRose:
            drawWashiTape(in: context, rect: rect, fill: primary, accent: accent, pattern: .stripes)
        case .driedLavender:
            drawDriedLavender(in: context, rect: rect, bloom: primary, stem: accent)
        case .pressedLeaf:
            drawPressedLeaf(in: context, rect: rect, leaf: primary, vein: accent)
        case .brassClip:
            drawBrassClip(in: context, rect: rect, primary: primary, shadow: accent)
        case .vintageTicket:
            drawVintageTicket(in: context, rect: rect, paper: primary, ink: accent)
        case .coffeeRing:
            drawCoffeeRing(in: context, rect: rect, outer: primary, inner: accent)
        case .tinyStars:
            drawTinyStars(in: context, rect: rect, primary: primary, accent: accent)
        case .waxHeart:
            drawWaxHeart(in: context, rect: rect, wax: primary, highlight: accent)
        case .dateLabel:
            drawDateLabel(in: context, rect: rect, paper: primary, border: accent)
        case .sleepingCat:
            drawSleepingCat(in: context, rect: rect, body: primary, accent: accent)
        }
        context.restoreGState()
    }

    // MARK: - Individual Handcrafted Sticker Primitives

    private enum TapePattern {
        case fibers
        case botanicalDots
        case stripes
    }

    private static func drawWashiTape(
        in context: CGContext,
        rect: CGRect,
        fill: UIColor,
        accent: UIColor,
        pattern: TapePattern
    ) {
        let inset = rect.insetBy(dx: 2, dy: 2)
        let path = CGMutablePath()
        let teeth = 5
        let toothW = min(5.0, inset.width * 0.06)
        let stepY = inset.height / CGFloat(teeth)

        path.move(to: CGPoint(x: inset.minX + toothW, y: inset.minY))
        path.addLine(to: CGPoint(x: inset.maxX - toothW, y: inset.minY))

        // Right torn edge
        for i in 0..<teeth {
            let midY = inset.minY + (CGFloat(i) + 0.5) * stepY
            let endY = inset.minY + CGFloat(i + 1) * stepY
            path.addLine(to: CGPoint(x: inset.maxX, y: midY))
            path.addLine(to: CGPoint(x: inset.maxX - toothW, y: endY))
        }

        path.addLine(to: CGPoint(x: inset.minX + toothW, y: inset.maxY))

        // Left torn edge
        for i in stride(from: teeth - 1, through: 0, by: -1) {
            let midY = inset.minY + (CGFloat(i) + 0.5) * stepY
            let startY = inset.minY + CGFloat(i) * stepY
            path.addLine(to: CGPoint(x: inset.minX, y: midY))
            path.addLine(to: CGPoint(x: inset.minX + toothW, y: startY))
        }
        path.closeSubpath()

        // Translucent paper tape body
        context.addPath(path)
        context.setFillColor(fill.withAlphaComponent(0.76).cgColor)
        context.fillPath()

        context.saveGState()
        context.addPath(path)
        context.clip()

        switch pattern {
        case .fibers:
            context.setStrokeColor(accent.withAlphaComponent(0.32).cgColor)
            context.setLineWidth(0.7)
            for row in 1...3 {
                let y = inset.minY + inset.height * CGFloat(row) / 4.0
                context.move(to: CGPoint(x: inset.minX, y: y))
                context.addLine(to: CGPoint(x: inset.maxX, y: y + (row % 2 == 0 ? 1.0 : -1.0)))
            }
            context.strokePath()
        case .botanicalDots:
            context.setFillColor(accent.withAlphaComponent(0.45).cgColor)
            let cols = 6
            for c in 0..<cols {
                let x = inset.minX + inset.width * (CGFloat(c) + 0.5) / CGFloat(cols)
                let y = inset.midY + (c % 2 == 0 ? -inset.height * 0.16 : inset.height * 0.16)
                context.fillEllipse(in: CGRect(x: x - 2.0, y: y - 2.0, width: 4.0, height: 4.0))
            }
        case .stripes:
            context.setStrokeColor(accent.withAlphaComponent(0.36).cgColor)
            context.setLineWidth(max(1.2, inset.height * 0.09))
            var x = inset.minX - inset.height
            while x < inset.maxX + inset.height {
                context.move(to: CGPoint(x: x, y: inset.maxY))
                context.addLine(to: CGPoint(x: x + inset.height * 0.85, y: inset.minY))
                x += max(7.0, inset.width * 0.13)
            }
            context.strokePath()
        }
        context.restoreGState()

        context.addPath(path)
        context.setStrokeColor(accent.withAlphaComponent(0.30).cgColor)
        context.setLineWidth(0.6)
        context.strokePath()
    }

    private static func drawDriedLavender(in context: CGContext, rect: CGRect, bloom: UIColor, stem: UIColor) {
        let cx = rect.midX
        // Slender curved stem
        context.setStrokeColor(stem.cgColor)
        context.setLineWidth(max(1.3, rect.width * 0.036))
        context.setLineCap(.round)
        context.move(to: CGPoint(x: cx - rect.width * 0.06, y: rect.maxY - rect.height * 0.06))
        context.addQuadCurve(
            to: CGPoint(x: cx + rect.width * 0.04, y: rect.minY + rect.height * 0.14),
            control: CGPoint(x: cx - rect.width * 0.02, y: rect.midY)
        )
        context.strokePath()

        // Small botanical tie ribbon near lower third
        let tieY = rect.minY + rect.height * 0.72
        context.setStrokeColor(UIColor(hex: "#CBB99B").cgColor)
        context.setLineWidth(max(1.2, rect.width * 0.032))
        context.move(to: CGPoint(x: cx - rect.width * 0.14, y: tieY))
        context.addLine(to: CGPoint(x: cx + rect.width * 0.10, y: tieY + 2))
        context.strokePath()

        // Layered lavender calyx buds along upper stem
        let levels = 6
        for idx in 0..<levels {
            let t = CGFloat(idx) / CGFloat(levels - 1)
            let y = rect.minY + rect.height * (0.14 + t * 0.44)
            let spread = rect.width * (0.11 + (1.0 - abs(t - 0.45)) * 0.12)
            let budW = rect.width * 0.16
            let budH = rect.height * 0.075

            context.setFillColor(bloom.withAlphaComponent(0.86 - t * 0.12).cgColor)
            context.fillEllipse(in: CGRect(x: cx - spread - budW * 0.5, y: y - budH * 0.5, width: budW, height: budH))
            context.fillEllipse(in: CGRect(x: cx + spread - budW * 0.5, y: y - budH * 0.4, width: budW, height: budH))
            if idx == 0 {
                context.fillEllipse(in: CGRect(x: cx - budW * 0.5, y: y - budH * 0.9, width: budW, height: budH))
            }
        }
    }

    private static func drawPressedLeaf(in context: CGContext, rect: CGRect, leaf: UIColor, vein: UIColor) {
        let leafPath = CGMutablePath()
        let bottom = CGPoint(x: rect.minX + rect.width * 0.24, y: rect.maxY - rect.height * 0.18)
        let tip = CGPoint(x: rect.maxX - rect.width * 0.16, y: rect.minY + rect.height * 0.14)

        leafPath.move(to: bottom)
        leafPath.addQuadCurve(
            to: tip,
            control: CGPoint(x: rect.minX + rect.width * 0.12, y: rect.minY + rect.height * 0.20)
        )
        leafPath.addQuadCurve(
            to: bottom,
            control: CGPoint(x: rect.maxX - rect.width * 0.08, y: rect.maxY - rect.height * 0.22)
        )
        leafPath.closeSubpath()

        context.addPath(leafPath)
        context.setFillColor(leaf.withAlphaComponent(0.84).cgColor)
        context.fillPath()

        context.addPath(leafPath)
        context.setStrokeColor(vein.withAlphaComponent(0.65).cgColor)
        context.setLineWidth(max(1.0, rect.width * 0.024))
        context.strokePath()

        // Stem + central midrib
        context.setStrokeColor(vein.withAlphaComponent(0.75).cgColor)
        context.setLineWidth(max(1.1, rect.width * 0.025))
        context.setLineCap(.round)
        context.move(to: CGPoint(x: rect.minX + rect.width * 0.12, y: rect.maxY - rect.height * 0.06))
        context.addLine(to: tip)
        context.strokePath()

        // Delicate lateral veins
        context.setLineWidth(max(0.7, rect.width * 0.014))
        for frac in [0.35, 0.55, 0.74] as [CGFloat] {
            let px = bottom.x + (tip.x - bottom.x) * frac
            let py = bottom.y + (tip.y - bottom.y) * frac
            context.move(to: CGPoint(x: px, y: py))
            context.addLine(to: CGPoint(x: px - rect.width * 0.12, y: py - rect.height * 0.14))
            context.move(to: CGPoint(x: px, y: py))
            context.addLine(to: CGPoint(x: px + rect.width * 0.14, y: py + rect.height * 0.04))
        }
        context.strokePath()
    }

    private static func drawBrassClip(in context: CGContext, rect: CGRect, primary: UIColor, shadow: UIColor) {
        let inset = rect.insetBy(dx: rect.width * 0.18, dy: rect.height * 0.08)
        let strokeW = max(2.0, rect.width * 0.085)

        let path = CGMutablePath()
        let outerR = inset.width * 0.45
        let innerR = inset.width * 0.28

        path.move(to: CGPoint(x: inset.midX - innerR, y: inset.maxY - inset.height * 0.25))
        path.addLine(to: CGPoint(x: inset.midX - innerR, y: inset.minY + outerR))
        path.addArc(
            center: CGPoint(x: inset.midX, y: inset.minY + outerR),
            radius: outerR,
            startAngle: .pi,
            endAngle: 0,
            clockwise: false
        )
        path.addLine(to: CGPoint(x: inset.midX + outerR, y: inset.maxY - outerR))
        path.addArc(
            center: CGPoint(x: inset.midX + (outerR - innerR) * 0.35, y: inset.maxY - outerR),
            radius: (outerR + innerR) * 0.5,
            startAngle: 0,
            endAngle: .pi,
            clockwise: false
        )
        path.addLine(to: CGPoint(x: inset.midX - innerR * 0.55, y: inset.minY + inset.height * 0.26))

        // Subtle metallic drop shadow
        context.saveGState()
        context.translateBy(x: 1.0, y: 1.5)
        context.addPath(path)
        context.setStrokeColor(shadow.withAlphaComponent(0.32).cgColor)
        context.setLineWidth(strokeW)
        context.setLineCap(.round)
        context.setLineJoin(.round)
        context.strokePath()
        context.restoreGState()

        context.addPath(path)
        context.setStrokeColor(primary.cgColor)
        context.setLineWidth(strokeW)
        context.setLineCap(.round)
        context.setLineJoin(.round)
        context.strokePath()
    }

    private static func drawVintageTicket(in context: CGContext, rect: CGRect, paper: UIColor, ink: UIColor) {
        let box = rect.insetBy(dx: 2, dy: 2)
        let notch = min(box.width, box.height) * 0.14

        let path = CGMutablePath()
        path.move(to: CGPoint(x: box.minX + notch, y: box.minY))
        path.addLine(to: CGPoint(x: box.maxX - notch, y: box.minY))
        path.addArc(center: CGPoint(x: box.maxX, y: box.minY), radius: notch, startAngle: .pi, endAngle: .pi * 0.5, clockwise: true)
        path.addLine(to: CGPoint(x: box.maxX, y: box.maxY - notch))
        path.addArc(center: CGPoint(x: box.maxX, y: box.maxY), radius: notch, startAngle: -.pi * 0.5, endAngle: .pi, clockwise: true)
        path.addLine(to: CGPoint(x: box.minX + notch, y: box.maxY))
        path.addArc(center: CGPoint(x: box.minX, y: box.maxY), radius: notch, startAngle: 0, endAngle: -.pi * 0.5, clockwise: true)
        path.addLine(to: CGPoint(x: box.minX, y: box.minY + notch))
        path.addArc(center: CGPoint(x: box.minX, y: box.minY), radius: notch, startAngle: .pi * 0.5, endAngle: 0, clockwise: true)
        path.closeSubpath()

        context.addPath(path)
        context.setFillColor(paper.cgColor)
        context.fillPath()

        context.addPath(path)
        context.setStrokeColor(ink.withAlphaComponent(0.70).cgColor)
        context.setLineWidth(1.0)
        context.strokePath()

        // Inner framed border + vertical stub perforation
        let inner = box.insetBy(dx: 5, dy: 5)
        context.setStrokeColor(ink.withAlphaComponent(0.45).cgColor)
        context.setLineWidth(0.75)
        context.stroke(inner)

        let stubX = inner.maxX - inner.width * 0.28
        context.setLineDash(phase: 0, lengths: [2.2, 2.2])
        context.move(to: CGPoint(x: stubX, y: inner.minY))
        context.addLine(to: CGPoint(x: stubX, y: inner.maxY))
        context.strokePath()
        context.setLineDash(phase: 0, lengths: [])

        // Printed vintage ticket typography
        UIGraphicsPushContext(context)
        let titleFont = UIFont.monospacedSystemFont(ofSize: max(7.0, box.height * 0.21), weight: .semibold)
        let titleAttr = NSAttributedString(
            string: "ADMIT ONE",
            attributes: [.font: titleFont, .foregroundColor: ink]
        )
        let titleSize = titleAttr.size()
        titleAttr.draw(at: CGPoint(x: inner.minX + (stubX - inner.minX - titleSize.width) * 0.5, y: inner.midY - titleSize.height * 0.55))

        let numFont = UIFont.monospacedSystemFont(ofSize: max(6.0, box.height * 0.16), weight: .regular)
        let numAttr = NSAttributedString(
            string: "042",
            attributes: [.font: numFont, .foregroundColor: ink.withAlphaComponent(0.78)]
        )
        let numSize = numAttr.size()
        numAttr.draw(at: CGPoint(x: stubX + (inner.maxX - stubX - numSize.width) * 0.5, y: inner.midY - numSize.height * 0.5))
        UIGraphicsPopContext()
    }

    private static func drawCoffeeRing(in context: CGContext, rect: CGRect, outer: UIColor, inner: UIColor) {
        let radius = min(rect.width, rect.height) * 0.40
        let center = CGPoint(x: rect.midX, y: rect.midY)

        // Translucent warm coffee stain base rim
        context.setStrokeColor(outer.withAlphaComponent(0.28).cgColor)
        context.setLineWidth(max(3.0, radius * 0.18))
        context.strokeEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))

        // Slightly offset darker dried-edge ring for organic cup authenticity
        context.setStrokeColor(inner.withAlphaComponent(0.36).cgColor)
        context.setLineWidth(max(1.2, radius * 0.06))
        context.strokeEllipse(in: CGRect(
            x: center.x - radius * 0.96 + 1.2,
            y: center.y - radius * 1.02 - 0.8,
            width: radius * 1.94,
            height: radius * 2.02
        ))

        // Tiny splashed coffee droplets near edge
        context.setFillColor(inner.withAlphaComponent(0.30).cgColor)
        context.fillEllipse(in: CGRect(x: center.x + radius * 0.92, y: center.y - radius * 0.72, width: 3.4, height: 3.0))
        context.fillEllipse(in: CGRect(x: center.x - radius * 1.04, y: center.y + radius * 0.45, width: 2.4, height: 2.4))
    }

    private static func drawTinyStars(in context: CGContext, rect: CGRect, primary: UIColor, accent: UIColor) {
        let stars: [(CGFloat, CGFloat, CGFloat)] = [
            (0.34, 0.42, 0.24),
            (0.70, 0.28, 0.16),
            (0.62, 0.70, 0.14)
        ]
        for (idx, item) in stars.enumerated() {
            let cx = rect.minX + rect.width * item.0
            let cy = rect.minY + rect.height * item.1
            let r = min(rect.width, rect.height) * item.2
            let path = CGMutablePath()
            path.move(to: CGPoint(x: cx, y: cy - r))
            path.addQuadCurve(to: CGPoint(x: cx + r, y: cy), control: CGPoint(x: cx + r * 0.18, y: cy - r * 0.18))
            path.addQuadCurve(to: CGPoint(x: cx, y: cy + r), control: CGPoint(x: cx + r * 0.18, y: cy + r * 0.18))
            path.addQuadCurve(to: CGPoint(x: cx - r, y: cy), control: CGPoint(x: cx - r * 0.18, y: cy + r * 0.18))
            path.addQuadCurve(to: CGPoint(x: cx, y: cy - r), control: CGPoint(x: cx - r * 0.18, y: cy - r * 0.18))
            path.closeSubpath()

            context.addPath(path)
            context.setFillColor((idx == 0 ? primary : accent).withAlphaComponent(0.88).cgColor)
            context.fillPath()
        }

        // Tiny gold dust pinpoints
        context.setFillColor(primary.withAlphaComponent(0.75).cgColor)
        for (px, py) in [(0.18, 0.72), (0.84, 0.56), (0.50, 0.16)] as [(CGFloat, CGFloat)] {
            context.fillEllipse(in: CGRect(
                x: rect.minX + rect.width * px - 1.6,
                y: rect.minY + rect.height * py - 1.6,
                width: 3.2,
                height: 3.2
            ))
        }
    }

    private static func drawWaxHeart(in context: CGContext, rect: CGRect, wax: UIColor, highlight: UIColor) {
        let side = min(rect.width, rect.height) * 0.84
        let disc = CGRect(x: rect.midX - side * 0.5, y: rect.midY - side * 0.5, width: side, height: side)

        context.setFillColor(wax.cgColor)
        context.fillEllipse(in: disc)

        let innerRing = disc.insetBy(dx: side * 0.13, dy: side * 0.13)
        context.setStrokeColor(highlight.withAlphaComponent(0.65).cgColor)
        context.setLineWidth(max(1.0, side * 0.04))
        context.strokeEllipse(in: innerRing)

        // Embossed heart motif
        let hr = side * 0.21
        let cx = rect.midX
        let cy = rect.midY + hr * 0.06
        let heart = CGMutablePath()
        heart.move(to: CGPoint(x: cx, y: cy + hr * 0.85))
        heart.addCurve(
            to: CGPoint(x: cx - hr, y: cy - hr * 0.20),
            control1: CGPoint(x: cx - hr * 0.95, y: cy + hr * 0.35),
            control2: CGPoint(x: cx - hr * 1.10, y: cy - hr * 0.05)
        )
        heart.addArc(center: CGPoint(x: cx - hr * 0.5, y: cy - hr * 0.25), radius: hr * 0.5, startAngle: .pi, endAngle: 0, clockwise: false)
        heart.addArc(center: CGPoint(x: cx + hr * 0.5, y: cy - hr * 0.25), radius: hr * 0.5, startAngle: .pi, endAngle: 0, clockwise: false)
        heart.addCurve(
            to: CGPoint(x: cx, y: cy + hr * 0.85),
            control1: CGPoint(x: cx + hr * 1.10, y: cy - hr * 0.05),
            control2: CGPoint(x: cx + hr * 0.95, y: cy + hr * 0.35)
        )
        heart.closeSubpath()

        context.addPath(heart)
        context.setFillColor(highlight.withAlphaComponent(0.85).cgColor)
        context.fillPath()
    }

    private static func drawDateLabel(in context: CGContext, rect: CGRect, paper: UIColor, border: UIColor) {
        let box = rect.insetBy(dx: 2, dy: 2)
        let path = UIBezierPath(roundedRect: box, cornerRadius: 5).cgPath
        context.addPath(path)
        context.setFillColor(paper.cgColor)
        context.fillPath()

        context.addPath(path)
        context.setStrokeColor(border.withAlphaComponent(0.75).cgColor)
        context.setLineWidth(1.1)
        context.strokePath()

        let inner = box.insetBy(dx: 3.5, dy: 3.5)
        context.setStrokeColor(border.withAlphaComponent(0.40).cgColor)
        context.setLineWidth(0.7)
        context.stroke(inner)

        // Subtle horizontal memo line
        let lineY = inner.maxY - inner.height * 0.34
        context.move(to: CGPoint(x: inner.minX + 6, y: lineY))
        context.addLine(to: CGPoint(x: inner.maxX - 6, y: lineY))
        context.strokePath()

        UIGraphicsPushContext(context)
        let font = UIFont.monospacedSystemFont(ofSize: max(6.5, box.height * 0.24), weight: .medium)
        let attr = NSAttributedString(
            string: "ARCHIVE · MEMO",
            attributes: [.font: font, .foregroundColor: border, .kern: 0.8]
        )
        let size = attr.size()
        attr.draw(at: CGPoint(x: inner.midX - size.width * 0.5, y: inner.minY + 3))
        UIGraphicsPopContext()
    }

    private static func drawSleepingCat(in context: CGContext, rect: CGRect, body: UIColor, accent: UIColor) {
        let w = rect.width
        let h = rect.height
        let minX = rect.minX
        let minY = rect.minY

        // Curled sleeping body oval
        let bodyRect = CGRect(x: minX + w * 0.14, y: minY + h * 0.34, width: w * 0.66, height: h * 0.50)
        context.setFillColor(body.cgColor)
        context.fillEllipse(in: bodyRect)

        // Resting head
        let headR = min(w, h) * 0.22
        let headCenter = CGPoint(x: minX + w * 0.30, y: minY + h * 0.52)
        context.fillEllipse(in: CGRect(x: headCenter.x - headR, y: headCenter.y - headR, width: headR * 2, height: headR * 2))

        // Pointed vintage cat ears
        let ears = CGMutablePath()
        ears.move(to: CGPoint(x: headCenter.x - headR * 0.82, y: headCenter.y - headR * 0.45))
        ears.addLine(to: CGPoint(x: headCenter.x - headR * 0.92, y: headCenter.y - headR * 1.45))
        ears.addLine(to: CGPoint(x: headCenter.x - headR * 0.16, y: headCenter.y - headR * 0.85))
        ears.closeSubpath()

        ears.move(to: CGPoint(x: headCenter.x + headR * 0.10, y: headCenter.y - headR * 0.85))
        ears.addLine(to: CGPoint(x: headCenter.x + headR * 0.72, y: headCenter.y - headR * 1.42))
        ears.addLine(to: CGPoint(x: headCenter.x + headR * 0.80, y: headCenter.y - headR * 0.45))
        ears.closeSubpath()
        context.addPath(ears)
        context.fillPath()

        // Curled tail hugging the side
        context.setStrokeColor(body.cgColor)
        context.setLineWidth(max(3.0, h * 0.10))
        context.setLineCap(.round)
        context.move(to: CGPoint(x: minX + w * 0.76, y: minY + h * 0.58))
        context.addQuadCurve(
            to: CGPoint(x: minX + w * 0.54, y: minY + h * 0.86),
            control: CGPoint(x: minX + w * 0.90, y: minY + h * 0.86)
        )
        context.strokePath()

        // Tiny peaceful closed-eye smile + warm rose cheek dot
        context.setStrokeColor(UIColor(hex: "#FFF9EE").withAlphaComponent(0.75).cgColor)
        context.setLineWidth(1.0)
        context.move(to: CGPoint(x: headCenter.x - headR * 0.45, y: headCenter.y + 1))
        context.addQuadCurve(
            to: CGPoint(x: headCenter.x - headR * 0.08, y: headCenter.y + 1),
            control: CGPoint(x: headCenter.x - headR * 0.26, y: headCenter.y + 3.5)
        )
        context.strokePath()

        context.setFillColor(accent.withAlphaComponent(0.85).cgColor)
        context.fillEllipse(in: CGRect(x: minX + w * 0.60, y: minY + h * 0.14, width: 6, height: 6))
    }
}

/// SwiftUI view wrapping `StickerRenderer.drawSticker` for pickers, studio gallery, and overlays.
struct VintageStickerView: View {
    let sticker: StickerManifest

    var body: some View {
        Canvas { canvasContext, size in
            canvasContext.withCGContext { cg in
                StickerRenderer.drawSticker(sticker, in: cg, rect: CGRect(origin: .zero, size: size))
            }
        }
    }
}

/// Interactive or read-only decoration overlay using normalized `[0, 1]` coordinates.
/// Never blocks typing on underlying paper when no sticker is tapped.
struct StickerCanvasOverlay: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let placements: [DecorationPlacementSnapshot]
    let pageIndex: Int
    let isInteractive: Bool
    var onUpdate: ((UUID, Double, Double, Double, Double) -> Void)? = nil
    var onDelete: ((UUID) -> Void)? = nil

    @State private var selectedID: UUID?
    @State private var activeDragID: UUID?
    @State private var dragTranslation: CGSize = .zero

    private let catalog = ThemeCatalog.shared

    var body: some View {
        let visible = placements
            .filter { $0.pageIndex == pageIndex }
            .sorted { $0.zIndex < $1.zIndex }

        GeometryReader { proxy in
            let canvasSize = proxy.size
            let proportionalScale = max(0.4, canvasSize.width / StickerRenderer.referenceCanvasWidth)

            ZStack {
                ForEach(visible) { item in
                    let manifest = catalog.sticker(id: item.assetID)
                    let drawW = CGFloat(manifest.baseWidth) * CGFloat(item.scale) * proportionalScale
                    let drawH = CGFloat(manifest.baseHeight) * CGFloat(item.scale) * proportionalScale
                    let isSelected = isInteractive && (selectedID == item.id)
                    let currentDrag = (activeDragID == item.id) ? dragTranslation : .zero

                    let posX = CGFloat(item.normalizedX) * canvasSize.width + currentDrag.width
                    let posY = CGFloat(item.normalizedY) * canvasSize.height + currentDrag.height

                    ZStack {
                        VintageStickerView(sticker: manifest)
                            .frame(width: drawW, height: drawH)
                            .rotationEffect(.radians(item.rotation))
                            .overlay {
                                if isSelected {
                                    RoundedRectangle(cornerRadius: 6)
                                        .strokeBorder(
                                            DesignTokens.Colors.warmBrown,
                                            style: StrokeStyle(lineWidth: 1.2, dash: [4, 3])
                                        )
                                        .frame(width: drawW + 12, height: drawH + 12)
                                        .rotationEffect(.radians(item.rotation))
                                }
                            }
                            .contentShape(Rectangle().size(width: max(44, drawW + 14), height: max(44, drawH + 14)))
                            .onTapGesture {
                                guard isInteractive else { return }
                                if selectedID == item.id {
                                    selectedID = nil
                                } else {
                                    selectedID = item.id
                                }
                            }
                            .gesture(
                                DragGesture(minimumDistance: 2)
                                    .onChanged { value in
                                        guard isInteractive else { return }
                                        selectedID = item.id
                                        activeDragID = item.id
                                        dragTranslation = value.translation
                                    }
                                    .onEnded { value in
                                        guard isInteractive else { return }
                                        let nextX = DecorationPlacementSnapshot.clampCoordinate(
                                            item.normalizedX + Double(value.translation.width / max(1, canvasSize.width))
                                        )
                                        let nextY = DecorationPlacementSnapshot.clampCoordinate(
                                            item.normalizedY + Double(value.translation.height / max(1, canvasSize.height))
                                        )
                                        activeDragID = nil
                                        dragTranslation = .zero
                                        onUpdate?(item.id, nextX, nextY, item.scale, item.rotation)
                                    }
                            )

                        if isSelected {
                            stickerControlPill(for: item)
                                .offset(y: (posY > 82) ? -(max(drawH, 44) * 0.5 + 32) : (max(drawH, 44) * 0.5 + 32))
                        }
                    }
                    .position(x: posX, y: posY)
                }
            }
            .frame(width: canvasSize.width, height: canvasSize.height)
            .allowsHitTesting(isInteractive && !visible.isEmpty)
        }
    }

    private func stickerControlPill(for item: DecorationPlacementSnapshot) -> some View {
        HStack(spacing: 4) {
            controlButton(icon: "minus.magnifyingglass", labelKey: "sticker.action.shrink") {
                let nextScale = DecorationPlacementSnapshot.clampScale(item.scale - 0.15)
                onUpdate?(item.id, item.normalizedX, item.normalizedY, nextScale, item.rotation)
            }
            controlButton(icon: "plus.magnifyingglass", labelKey: "sticker.action.grow") {
                let nextScale = DecorationPlacementSnapshot.clampScale(item.scale + 0.15)
                onUpdate?(item.id, item.normalizedX, item.normalizedY, nextScale, item.rotation)
            }
            controlButton(icon: "rotate.left", labelKey: "sticker.action.rotate_left") {
                onUpdate?(item.id, item.normalizedX, item.normalizedY, item.scale, item.rotation - .pi / 12.0)
            }
            controlButton(icon: "rotate.right", labelKey: "sticker.action.rotate_right") {
                onUpdate?(item.id, item.normalizedX, item.normalizedY, item.scale, item.rotation + .pi / 12.0)
            }
            controlButton(icon: "trash", labelKey: "editor.action.delete", tint: DesignTokens.Colors.destructiveRust) {
                selectedID = nil
                onDelete?(item.id)
            }
            controlButton(icon: "checkmark", labelKey: "editor.action.done", tint: DesignTokens.Colors.sageAccent) {
                selectedID = nil
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(DesignTokens.Colors.surfaceElevated)
                .overlay(Capsule().stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8))
                .shadow(color: DesignTokens.Colors.shadowTint.opacity(0.18), radius: 8, y: 3)
        )
        .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: selectedID)
    }

    private func controlButton(
        icon: String,
        labelKey: String,
        tint: Color = DesignTokens.Colors.inkPrimaryUI,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(tint)
                .frame(width: 32, height: 32)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(LocalizedStringKey(labelKey)))
    }
}

/// Sticker drawer sheet presenting all 12 curated vintage stationery stickers.
struct StickerPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    let onSelectSticker: (StickerManifest) -> Void

    private let catalog = ThemeCatalog.shared
    private let columns = [GridItem(.adaptive(minimum: 98), spacing: DesignTokens.Spacing.sm)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: DesignTokens.Spacing.sm) {
                    ForEach(catalog.stickers) { sticker in
                        Button {
                            onSelectSticker(sticker)
                            dismiss()
                        } label: {
                            VStack(spacing: 8) {
                                VintageStickerView(sticker: sticker)
                                    .aspectRatio(
                                        CGFloat(sticker.baseWidth / max(1, sticker.baseHeight)),
                                        contentMode: .fit
                                    )
                                    .frame(maxWidth: 68, maxHeight: 54)
                                    .frame(height: 58)

                                Text(LocalizedStringKey(sticker.localizedNameKey))
                                    .font(DesignTokens.Typography.uiCaption)
                                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .padding(.horizontal, 6)
                            .background(
                                RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                                    .fill(DesignTokens.Colors.surfaceElevated)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                                            .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8)
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(DesignTokens.Spacing.md)
            }
            .background(DesignTokens.Colors.deskBackground)
            .navigationTitle(Text("sticker.picker.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "editor.action.done")) {
                        dismiss()
                    }
                    .foregroundStyle(DesignTokens.Colors.warmBrown)
                }
            }
        }
    }
}
