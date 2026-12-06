import CoreGraphics
import SwiftUI
import UIKit

// MARK: - Shared Core Graphics Stationery Renderers (Live UI + Offscreen Export Parity)

enum StationeryRenderer {
    /// Draws a perforated vintage postage stamp with one of 6 original minimalist illustrations.
    static func drawStamp(
        _ stamp: StampManifest,
        in context: CGContext,
        rect: CGRect
    ) {
        context.saveGState()

        // Outer cream perforated paper base
        let toothRadius = max(2.0, min(rect.width, rect.height) * 0.048)
        let paperBase = UIColor(hex: "#FCF8EE").cgColor
        context.setFillColor(paperBase)
        context.setShadow(
            offset: CGSize(width: 0, height: 1.5),
            blur: 3.0,
            color: UIColor(hex: "#302D29").withAlphaComponent(0.18).cgColor
        )
        let stampPath = perforatedStampPath(rect: rect, toothRadius: toothRadius)
        context.addPath(stampPath)
        context.fillPath()
        context.setShadow(offset: .zero, blur: 0, color: nil)

        // Subtle outer hairline
        context.setStrokeColor(UIColor(hex: "#D7CCB8").cgColor)
        context.setLineWidth(0.7)
        context.addPath(stampPath)
        context.strokePath()

        // Inner colored artwork frame
        let inset = max(4.5, min(rect.width, rect.height) * 0.10)
        let innerRect = rect.insetBy(dx: inset, dy: inset)
        let accent = UIColor(hex: stamp.accentHex)
        let bg = UIColor(hex: stamp.backgroundHex)

        context.setFillColor(bg.cgColor)
        context.fill(innerRect)
        context.setStrokeColor(accent.withAlphaComponent(0.55).cgColor)
        context.setLineWidth(0.8)
        context.stroke(innerRect)

        // Draw original vector emblem inside inner frame
        let artRect = CGRect(
            x: innerRect.minX + innerRect.width * 0.14,
            y: innerRect.minY + innerRect.height * 0.14,
            width: innerRect.width * 0.72,
            height: innerRect.height * 0.58
        )
        drawStampArtwork(stamp.artwork, in: context, rect: artRect, accent: accent)

        // Denomination + POSTAGE micro-label at bottom of stamp
        let fontSize = max(7.0, innerRect.height * 0.14)
        let font = UIFont.monospacedSystemFont(ofSize: fontSize, weight: .semibold)
        let denomAttr = NSAttributedString(
            string: stamp.denomination,
            attributes: [.font: font, .foregroundColor: accent]
        )
        let denomSize = denomAttr.size()
        UIGraphicsPushContext(context)
        denomAttr.draw(at: CGPoint(
            x: innerRect.maxX - denomSize.width - 3,
            y: innerRect.maxY - denomSize.height - 2
        ))
        UIGraphicsPopContext()

        context.restoreGState()
    }

    private static func perforatedStampPath(rect: CGRect, toothRadius r: CGFloat) -> CGPath {
        let path = CGMutablePath()
        path.addRect(rect)

        // Subtract semicircular notches cleanly using even-odd clip or construct serrated outline.
        // Construct clean serrated outline for solid shadow + stroke parity.
        let outline = CGMutablePath()
        let step = r * 2.7
        let hCount = max(3, Int(floor((rect.width - r * 2) / step)))
        let vCount = max(3, Int(floor((rect.height - r * 2) / step)))
        let hSpacing = (rect.width - r * 2) / CGFloat(hCount)
        let vSpacing = (rect.height - r * 2) / CGFloat(vCount)

        outline.move(to: CGPoint(x: rect.minX, y: rect.minY))
        // Top edge
        for i in 0..<hCount {
            let cx = rect.minX + r + (CGFloat(i) + 0.5) * hSpacing
            outline.addLine(to: CGPoint(x: cx - r * 0.75, y: rect.minY))
            outline.addArc(center: CGPoint(x: cx, y: rect.minY), radius: r * 0.75, startAngle: .pi, endAngle: 0, clockwise: true)
        }
        outline.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        // Right edge
        for i in 0..<vCount {
            let cy = rect.minY + r + (CGFloat(i) + 0.5) * vSpacing
            outline.addLine(to: CGPoint(x: rect.maxX, y: cy - r * 0.75))
            outline.addArc(center: CGPoint(x: rect.maxX, y: cy), radius: r * 0.75, startAngle: -.pi / 2, endAngle: .pi / 2, clockwise: true)
        }
        outline.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        // Bottom edge
        for i in (0..<hCount).reversed() {
            let cx = rect.minX + r + (CGFloat(i) + 0.5) * hSpacing
            outline.addLine(to: CGPoint(x: cx + r * 0.75, y: rect.maxY))
            outline.addArc(center: CGPoint(x: cx, y: rect.maxY), radius: r * 0.75, startAngle: 0, endAngle: .pi, clockwise: true)
        }
        outline.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        // Left edge
        for i in (0..<vCount).reversed() {
            let cy = rect.minY + r + (CGFloat(i) + 0.5) * vSpacing
            outline.addLine(to: CGPoint(x: rect.minX, y: cy + r * 0.75))
            outline.addArc(center: CGPoint(x: rect.minX, y: cy), radius: r * 0.75, startAngle: .pi / 2, endAngle: -.pi / 2, clockwise: true)
        }
        outline.closeSubpath()
        return outline
    }

    private static func drawStampArtwork(
        _ kind: StampArtworkKind,
        in context: CGContext,
        rect: CGRect,
        accent: UIColor
    ) {
        context.saveGState()
        context.setStrokeColor(accent.cgColor)
        context.setFillColor(accent.withAlphaComponent(0.24).cgColor)
        let lw = max(1.1, min(rect.width, rect.height) * 0.045)
        context.setLineWidth(lw)
        context.setLineCap(.round)
        context.setLineJoin(.round)

        let w = rect.width
        let h = rect.height
        let x0 = rect.minX
        let y0 = rect.minY

        switch kind {
        case .fern:
            context.move(to: CGPoint(x: x0 + w * 0.50, y: y0 + h * 0.94))
            context.addQuadCurve(to: CGPoint(x: x0 + w * 0.54, y: y0 + h * 0.08), control: CGPoint(x: x0 + w * 0.44, y: y0 + h * 0.50))
            context.strokePath()
            for idx in 0..<5 {
                let frac = 0.22 + CGFloat(idx) * 0.14
                let span = (0.34 - abs(frac - 0.50) * 0.45) * w
                let cy = y0 + h * frac
                context.move(to: CGPoint(x: x0 + w * 0.50, y: cy))
                context.addQuadCurve(to: CGPoint(x: x0 + w * 0.50 - span, y: cy - h * 0.08), control: CGPoint(x: x0 + w * 0.50 - span * 0.5, y: cy - h * 0.02))
                context.move(to: CGPoint(x: x0 + w * 0.50, y: cy))
                context.addQuadCurve(to: CGPoint(x: x0 + w * 0.50 + span, y: cy - h * 0.08), control: CGPoint(x: x0 + w * 0.50 + span * 0.5, y: cy - h * 0.02))
                context.strokePath()
            }

        case .lighthouse:
            // Tower silhouette + beacon rays + sea line
            let tower = CGMutablePath()
            tower.move(to: CGPoint(x: x0 + w * 0.36, y: y0 + h * 0.88))
            tower.addLine(to: CGPoint(x: x0 + w * 0.43, y: y0 + h * 0.28))
            tower.addLine(to: CGPoint(x: x0 + w * 0.57, y: y0 + h * 0.28))
            tower.addLine(to: CGPoint(x: x0 + w * 0.64, y: y0 + h * 0.88))
            tower.closeSubpath()
            context.addPath(tower)
            context.drawPath(using: .fillStroke)
            // Lantern dome
            context.stroke(CGRect(x: x0 + w * 0.43, y: y0 + h * 0.16, width: w * 0.14, height: h * 0.12))
            // Beacon beams
            context.move(to: CGPoint(x: x0 + w * 0.34, y: y0 + h * 0.20))
            context.addLine(to: CGPoint(x: x0 + w * 0.12, y: y0 + h * 0.12))
            context.move(to: CGPoint(x: x0 + w * 0.66, y: y0 + h * 0.20))
            context.addLine(to: CGPoint(x: x0 + w * 0.88, y: y0 + h * 0.12))
            // Sea wave
            context.move(to: CGPoint(x: x0 + w * 0.10, y: y0 + h * 0.90))
            context.addLine(to: CGPoint(x: x0 + w * 0.90, y: y0 + h * 0.90))
            context.strokePath()

        case .crescent:
            let center = CGPoint(x: x0 + w * 0.50, y: y0 + h * 0.52)
            let radius = min(w, h) * 0.34
            context.addArc(center: center, radius: radius, startAngle: .pi * 0.22, endAngle: .pi * 1.72, clockwise: false)
            context.addQuadCurve(to: CGPoint(x: center.x + cos(.pi * 0.22) * radius, y: center.y + sin(.pi * 0.22) * radius), control: CGPoint(x: center.x - radius * 0.15, y: center.y))
            context.drawPath(using: .fillStroke)
            // Companion tiny stars
            context.setFillColor(accent.cgColor)
            context.fillEllipse(in: CGRect(x: x0 + w * 0.72, y: y0 + h * 0.22, width: lw * 2.2, height: lw * 2.2))
            context.fillEllipse(in: CGRect(x: x0 + w * 0.20, y: y0 + h * 0.28, width: lw * 1.6, height: lw * 1.6))

        case .coffee:
            // Cup body + handle + saucer + gentle steam curls
            let cupRect = CGRect(x: x0 + w * 0.22, y: y0 + h * 0.42, width: w * 0.48, height: h * 0.40)
            let cupPath = UIBezierPath(roundedRect: cupRect, byRoundingCorners: [.bottomLeft, .bottomRight], cornerRadii: CGSize(width: w * 0.14, height: w * 0.14))
            context.addPath(cupPath.cgPath)
            context.drawPath(using: .fillStroke)
            context.addArc(center: CGPoint(x: cupRect.maxX, y: cupRect.midY), radius: h * 0.12, startAngle: -.pi / 2, endAngle: .pi / 2, clockwise: false)
            context.strokePath()
            // Saucer
            context.move(to: CGPoint(x: x0 + w * 0.14, y: y0 + h * 0.88))
            context.addLine(to: CGPoint(x: x0 + w * 0.78, y: y0 + h * 0.88))
            // Steam lines
            for sx in [0.36, 0.52] {
                context.move(to: CGPoint(x: x0 + w * sx, y: y0 + h * 0.34))
                context.addCurve(to: CGPoint(x: x0 + w * sx, y: y0 + h * 0.12), control1: CGPoint(x: x0 + w * (sx - 0.06), y: y0 + h * 0.26), control2: CGPoint(x: x0 + w * (sx + 0.06), y: y0 + h * 0.18))
            }
            context.strokePath()

        case .camera:
            let bodyRect = CGRect(x: x0 + w * 0.12, y: y0 + h * 0.30, width: w * 0.76, height: h * 0.52)
            let bodyPath = UIBezierPath(roundedRect: bodyRect, cornerRadius: w * 0.08)
            context.addPath(bodyPath.cgPath)
            context.drawPath(using: .fillStroke)
            // Viewfinder bump
            context.stroke(CGRect(x: x0 + w * 0.32, y: y0 + h * 0.18, width: w * 0.26, height: h * 0.12))
            // Lens circles
            let lensRadius = min(w, h) * 0.18
            let lensCenter = CGPoint(x: bodyRect.midX, y: bodyRect.midY)
            context.strokeEllipse(in: CGRect(x: lensCenter.x - lensRadius, y: lensCenter.y - lensRadius, width: lensRadius * 2, height: lensRadius * 2))
            context.strokeEllipse(in: CGRect(x: lensCenter.x - lensRadius * 0.45, y: lensCenter.y - lensRadius * 0.45, width: lensRadius * 0.9, height: lensRadius * 0.9))

        case .bird:
            // Graceful flying post-bird silhouette
            let bird = CGMutablePath()
            bird.move(to: CGPoint(x: x0 + w * 0.16, y: y0 + h * 0.62))
            bird.addQuadCurve(to: CGPoint(x: x0 + w * 0.78, y: y0 + h * 0.38), control: CGPoint(x: x0 + w * 0.46, y: y0 + h * 0.78))
            bird.addQuadCurve(to: CGPoint(x: x0 + w * 0.56, y: y0 + h * 0.20), control: CGPoint(x: x0 + w * 0.72, y: y0 + h * 0.20))
            bird.addQuadCurve(to: CGPoint(x: x0 + w * 0.16, y: y0 + h * 0.62), control: CGPoint(x: x0 + w * 0.36, y: y0 + h * 0.28))
            context.addPath(bird)
            context.drawPath(using: .fillStroke)
            // Beak
            context.move(to: CGPoint(x: x0 + w * 0.78, y: y0 + h * 0.38))
            context.addLine(to: CGPoint(x: x0 + w * 0.88, y: y0 + h * 0.42))
            context.strokePath()
        }

        context.restoreGState()
    }

    /// Draws a dynamic date postmark (circle + waves, airmail box, or botanical ring).
    static func drawPostmark(
        _ postmark: PostmarkManifest,
        date: Date,
        location: String,
        in context: CGContext,
        rect: CGRect
    ) {
        let ink = UIColor(hex: postmark.inkHex).withAlphaComponent(0.68)
        let formatter = DateFormatter()
        formatter.dateFormat = "dd MMM yyyy"
        let dateText = formatter.string(from: date).uppercased()
        let placeText = location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "RETRO POST"
            : String(location.trimmingCharacters(in: .whitespacesAndNewlines).prefix(14)).uppercased()

        context.saveGState()
        context.setStrokeColor(ink.cgColor)
        context.setFillColor(ink.cgColor)

        switch postmark.style {
        case .circleWaves:
            let diameter = min(rect.height * 0.88, rect.width * 0.52)
            let circleRect = CGRect(x: rect.minX + 2, y: rect.midY - diameter * 0.5, width: diameter, height: diameter)
            context.setLineWidth(1.2)
            context.strokeEllipse(in: circleRect)
            context.setLineWidth(0.6)
            context.strokeEllipse(in: circleRect.insetBy(dx: 3.5, dy: 3.5))

            // Horizontal cancellation wave lines extending right of circle
            let waveStartX = circleRect.maxX + 4
            let waveEndX = rect.maxX - 2
            if waveEndX > waveStartX + 12 {
                context.setLineWidth(1.0)
                for row in 0..<4 {
                    let y = circleRect.minY + diameter * (0.22 + CGFloat(row) * 0.18)
                    context.move(to: CGPoint(x: waveStartX, y: y))
                    let segs = 4
                    let segW = (waveEndX - waveStartX) / CGFloat(segs)
                    for s in 0..<segs {
                        let sx = waveStartX + CGFloat(s) * segW
                        let ctrlY = s.isMultiple(of: 2) ? (y - 3.5) : (y + 3.5)
                        context.addQuadCurve(to: CGPoint(x: sx + segW, y: y), control: CGPoint(x: sx + segW * 0.5, y: ctrlY))
                    }
                    context.strokePath()
                }
            }

            drawCenteredStampText(placeText, fontSize: max(6.0, diameter * 0.13), color: ink, center: CGPoint(x: circleRect.midX, y: circleRect.midY - diameter * 0.15), in: context)
            drawCenteredStampText(dateText, fontSize: max(5.5, diameter * 0.12), color: ink, center: CGPoint(x: circleRect.midX, y: circleRect.midY + diameter * 0.12), in: context)

        case .airmailRect:
            let box = rect.insetBy(dx: 4, dy: rect.height * 0.16)
            context.setLineWidth(1.4)
            context.stroke(box)
            context.setLineWidth(0.6)
            context.stroke(box.insetBy(dx: 3, dy: 3))
            drawCenteredStampText("PAR AVION · \(placeText)", fontSize: max(6.5, box.height * 0.22), color: ink, center: CGPoint(x: box.midX, y: box.midY - box.height * 0.18), in: context)
            drawCenteredStampText(dateText, fontSize: max(6.0, box.height * 0.20), color: ink, center: CGPoint(x: box.midX, y: box.midY + box.height * 0.18), in: context)

        case .botanicalRing:
            let diameter = min(rect.height * 0.90, rect.width * 0.72)
            let circleRect = CGRect(x: rect.midX - diameter * 0.5, y: rect.midY - diameter * 0.5, width: diameter, height: diameter)
            context.setLineWidth(1.1)
            context.setLineDash(phase: 0, lengths: [3, 2])
            context.strokeEllipse(in: circleRect)
            context.setLineDash(phase: 0, lengths: [])
            context.setLineWidth(0.8)
            context.strokeEllipse(in: circleRect.insetBy(dx: 4, dy: 4))
            drawCenteredStampText("★ \(placeText) ★", fontSize: max(6.0, diameter * 0.12), color: ink, center: CGPoint(x: circleRect.midX, y: circleRect.midY - diameter * 0.14), in: context)
            drawCenteredStampText(dateText, fontSize: max(6.0, diameter * 0.12), color: ink, center: CGPoint(x: circleRect.midX, y: circleRect.midY + diameter * 0.14), in: context)
        }

        context.restoreGState()
    }

    private static func drawCenteredStampText(
        _ text: String,
        fontSize: CGFloat,
        color: UIColor,
        center: CGPoint,
        in context: CGContext
    ) {
        let font = UIFont.monospacedSystemFont(ofSize: fontSize, weight: .semibold)
        let attr = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color])
        let size = attr.size()
        UIGraphicsPushContext(context)
        attr.draw(at: CGPoint(x: center.x - size.width * 0.5, y: center.y - size.height * 0.5))
        UIGraphicsPopContext()
    }

    /// Draws an organic scalloped wax seal with specular lighting and embossed vector emblem.
    static func drawWaxSeal(
        _ seal: WaxSealManifest,
        in context: CGContext,
        rect: CGRect
    ) {
        context.saveGState()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) * 0.46

        // Organic slightly irregular wax perimeter
        let blobPath = CGMutablePath()
        let segments = 24
        for i in 0...segments {
            let angle = (CGFloat(i) / CGFloat(segments)) * .pi * 2.0
            let wobble = 1.0 + 0.05 * sin(angle * 5.0 + 0.6) + 0.03 * cos(angle * 3.0)
            let r = radius * wobble
            let pt = CGPoint(x: center.x + cos(angle) * r, y: center.y + sin(angle) * r)
            if i == 0 { blobPath.move(to: pt) } else { blobPath.addLine(to: pt) }
        }
        blobPath.closeSubpath()

        let primary = UIColor(hex: seal.waxPrimaryHex)
        let highlight = UIColor(hex: seal.waxHighlightHex)
        let shadow = UIColor(hex: seal.waxShadowHex)

        context.setShadow(
            offset: CGSize(width: 0, height: radius * 0.12),
            blur: radius * 0.22,
            color: UIColor(hex: "#302D29").withAlphaComponent(0.32).cgColor
        )
        context.setFillColor(primary.cgColor)
        context.addPath(blobPath)
        context.fillPath()
        context.setShadow(offset: .zero, blur: 0, color: nil)

        // Clip inside wax blob for glossy radial shading
        context.addPath(blobPath)
        context.clip()
        if let gradient = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [highlight.cgColor, primary.cgColor, shadow.cgColor] as CFArray,
            locations: [0.0, 0.58, 1.0]
        ) {
            context.drawRadialGradient(
                gradient,
                startCenter: CGPoint(x: center.x - radius * 0.25, y: center.y - radius * 0.28),
                startRadius: radius * 0.05,
                endCenter: center,
                endRadius: radius * 1.15,
                options: [.drawsAfterEndLocation]
            )
        }

        // Recessed inner ring
        let innerR = radius * 0.72
        let innerRect = CGRect(x: center.x - innerR, y: center.y - innerR, width: innerR * 2, height: innerR * 2)
        context.setStrokeColor(shadow.withAlphaComponent(0.70).cgColor)
        context.setLineWidth(max(1.2, radius * 0.08))
        context.strokeEllipse(in: innerRect)

        context.setStrokeColor(highlight.withAlphaComponent(0.55).cgColor)
        context.setLineWidth(max(0.8, radius * 0.04))
        context.strokeEllipse(in: innerRect.insetBy(dx: 1.5, dy: 1.5))

        // Embossed central emblem
        let embRect = innerRect.insetBy(dx: innerR * 0.34, dy: innerR * 0.34)
        context.setStrokeColor(highlight.withAlphaComponent(0.85).cgColor)
        context.setLineWidth(max(1.1, radius * 0.06))
        context.setLineCap(.round)
        context.setLineJoin(.round)

        switch seal.emblem {
        case .rose:
            // Minimalist embossed rose spiral
            let c = CGPoint(x: embRect.midX, y: embRect.midY)
            let steps = 36
            for i in 0...steps {
                let t = CGFloat(i) / CGFloat(steps)
                let a = t * 4.2 * .pi
                let r = t * embRect.width * 0.48
                let pt = CGPoint(x: c.x + cos(a) * r, y: c.y + sin(a) * r)
                if i == 0 { context.move(to: pt) } else { context.addLine(to: pt) }
            }
            context.strokePath()

        case .crescentStar:
            let c = CGPoint(x: embRect.midX, y: embRect.midY)
            let r = embRect.width * 0.42
            context.addArc(center: c, radius: r, startAngle: .pi * 0.25, endAngle: .pi * 1.75, clockwise: false)
            context.strokePath()
            // Tiny 4-point star inside crescent
            let sc = CGPoint(x: c.x + r * 0.22, y: c.y)
            let sr = r * 0.28
            context.move(to: CGPoint(x: sc.x, y: sc.y - sr))
            context.addLine(to: CGPoint(x: sc.x, y: sc.y + sr))
            context.move(to: CGPoint(x: sc.x - sr, y: sc.y))
            context.addLine(to: CGPoint(x: sc.x + sr, y: sc.y))
            context.strokePath()

        case .leaf:
            context.move(to: CGPoint(x: embRect.minX + embRect.width * 0.15, y: embRect.maxY - embRect.height * 0.15))
            context.addQuadCurve(to: CGPoint(x: embRect.maxX - embRect.width * 0.15, y: embRect.minY + embRect.height * 0.15), control: CGPoint(x: embRect.minX + embRect.width * 0.15, y: embRect.minY + embRect.height * 0.18))
            context.addQuadCurve(to: CGPoint(x: embRect.minX + embRect.width * 0.15, y: embRect.maxY - embRect.height * 0.15), control: CGPoint(x: embRect.maxX - embRect.width * 0.15, y: embRect.maxY - embRect.height * 0.18))
            context.move(to: CGPoint(x: embRect.minX + embRect.width * 0.18, y: embRect.maxY - embRect.height * 0.18))
            context.addLine(to: CGPoint(x: embRect.maxX - embRect.width * 0.26, y: embRect.minY + embRect.height * 0.26))
            context.strokePath()
        }

        context.restoreGState()
    }
}

// MARK: - SwiftUI Wrappers

struct VintageStampView: View {
    let stamp: StampManifest
    var width: CGFloat = 56

    var body: some View {
        Canvas { canvasContext, size in
            canvasContext.withCGContext { cg in
                StationeryRenderer.drawStamp(stamp, in: cg, rect: CGRect(origin: .zero, size: size))
            }
        }
        .frame(width: width, height: width * 1.25)
        .accessibilityLabel(Text(LocalizedStringKey(stamp.localizedNameKey)))
    }
}

struct VintagePostmarkView: View {
    let postmark: PostmarkManifest
    let date: Date
    var location: String = ""
    var width: CGFloat = 110
    var height: CGFloat = 54

    var body: some View {
        Canvas { canvasContext, size in
            canvasContext.withCGContext { cg in
                StationeryRenderer.drawPostmark(postmark, date: date, location: location, in: cg, rect: CGRect(origin: .zero, size: size))
            }
        }
        .frame(width: width, height: height)
        .accessibilityHidden(true)
    }
}

struct VintageWaxSealView: View {
    let seal: WaxSealManifest
    var size: CGFloat = 52

    var body: some View {
        Canvas { canvasContext, canvasSize in
            canvasContext.withCGContext { cg in
                StationeryRenderer.drawWaxSeal(seal, in: cg, rect: CGRect(origin: .zero, size: canvasSize))
            }
        }
        .frame(width: size, height: size)
        .accessibilityLabel(Text(LocalizedStringKey(seal.localizedNameKey)))
    }
}

/// Interactive vintage envelope visual supporting open/folded/sealed states for Letter cards & sealing ritual.
struct VintageEnvelopeView: View {
    let envelope: EnvelopeThemeManifest
    let waxSeal: WaxSealManifest
    let stamp: StampManifest?
    let recipient: String
    let isSealed: Bool
    var showLetterPeeking: Bool = false

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            let h = proxy.size.height

            ZStack {
                // Envelope body
                RoundedRectangle(cornerRadius: DesignTokens.Radii.envelope, style: .continuous)
                    .fill(Color(hex: envelope.bodyHex))
                    .overlay(
                        RoundedRectangle(cornerRadius: DesignTokens.Radii.envelope, style: .continuous)
                            .stroke(Color(hex: envelope.strokeHex), lineWidth: 1)
                    )
                    .analogPaperShadow(lifted: isSealed)

                // Peeking letter sheet when not yet sealed
                if showLetterPeeking && !isSealed {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(DesignTokens.Colors.paperIvory)
                        .overlay(RoundedRectangle(cornerRadius: 2).stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.7))
                        .frame(width: w * 0.84, height: h * 0.62)
                        .offset(y: -h * 0.26)
                }

                // Bottom diagonal fold lines
                Path { path in
                    path.move(to: CGPoint(x: 2, y: h - 2))
                    path.addLine(to: CGPoint(x: w * 0.5, y: h * 0.44))
                    path.addLine(to: CGPoint(x: w - 2, y: h - 2))
                }
                .stroke(Color(hex: envelope.strokeHex).opacity(0.65), lineWidth: 1)

                // Top triangular flap (closed when sealed, raised slightly when open)
                Path { path in
                    path.move(to: CGPoint(x: 2, y: 2))
                    path.addLine(to: CGPoint(x: w * 0.5, y: isSealed ? h * 0.56 : h * 0.30))
                    path.addLine(to: CGPoint(x: w - 2, y: 2))
                    path.closeSubpath()
                }
                .fill(Color(hex: envelope.flapHex))
                .overlay(
                    Path { path in
                        path.move(to: CGPoint(x: 2, y: 2))
                        path.addLine(to: CGPoint(x: w * 0.5, y: isSealed ? h * 0.56 : h * 0.30))
                        path.addLine(to: CGPoint(x: w - 2, y: 2))
                    }
                    .stroke(Color(hex: envelope.strokeHex).opacity(0.85), lineWidth: 1)
                )
                .shadow(color: DesignTokens.Colors.shadowTint.opacity(0.10), radius: 4, y: 2)

                // Optional top-right postage stamp
                if let stamp {
                    VintageStampView(stamp: stamp, width: min(44, w * 0.16))
                        .position(x: w - max(30, w * 0.13), y: max(32, h * 0.24))
                }

                // Recipient handwriting-style mono label at lower left
                if !recipient.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("TO:")
                            .font(.system(size: max(8, h * 0.045), weight: .semibold, design: .monospaced))
                            .foregroundStyle(Color(hex: envelope.textHex).opacity(0.6))
                        Text(recipient)
                            .font(.system(size: max(11, h * 0.072), design: .serif))
                            .foregroundStyle(Color(hex: envelope.textHex))
                            .lineLimit(1)
                    }
                    .position(x: w * 0.28, y: h * 0.78)
                }

                // Central Wax Seal Emblem
                VintageWaxSealView(seal: waxSeal, size: min(56, h * 0.30))
                    .scaleEffect(isSealed ? 1.0 : 0.78)
                    .opacity(isSealed ? 1.0 : 0.65)
                    .position(x: w * 0.5, y: isSealed ? h * 0.56 : h * 0.32)
            }
        }
        .aspectRatio(1.52, contentMode: .fit)
    }
}
