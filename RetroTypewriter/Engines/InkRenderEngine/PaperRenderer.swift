import CoreGraphics
import SwiftUI
import UIKit

/// Shared paper texture, rules, margin line, and warm vignette renderer used by
/// both SwiftUI paper surfaces and offscreen Core Graphics export contexts.
enum PaperRenderer {
    static func drawPaperBackground(
        in context: CGContext,
        rect: CGRect,
        paper: PaperThemeManifest,
        lineHeight: CGFloat,
        topInset: CGFloat,
        leftMarginX: CGFloat,
        useDarkDeskAdaptation: Bool,
        scale: CGFloat = 1.0
    ) {
        let bgHex = useDarkDeskAdaptation ? paper.darkModeBackgroundHex : paper.backgroundHex
        let backgroundColor = UIColor(hex: bgHex)

        context.saveGState()
        context.setFillColor(backgroundColor.cgColor)
        context.fill(rect)

        // Subtle deterministic cotton paper fibers (reproducible, zero external bitmap dependency).
        drawProceduralPaperGrain(
            in: context,
            rect: rect,
            opacity: CGFloat(paper.grainOpacity),
            seed: UInt64(paper.id.hashValue & 0x7FFF_FFFF)
        )

        // Optional lined / grid paper guide lines aligned cleanly to typography line height.
        switch paper.ruleStyle {
        case .lined:
            drawLinedRules(
                in: context,
                rect: rect,
                lineHeight: max(18 * scale, lineHeight),
                topInset: topInset,
                leftMarginX: leftMarginX,
                ruleColor: UIColor(hex: paper.ruleColorHex),
                marginColor: UIColor(hex: paper.marginLineColorHex),
                scale: scale
            )
        case .grid:
            drawGridRules(
                in: context,
                rect: rect,
                step: 18 * scale,
                ruleColor: UIColor(hex: paper.ruleColorHex),
                scale: scale
            )
        case .cottonFrame:
            drawCottonLetterFrame(
                in: context,
                rect: rect,
                frameColor: UIColor(hex: paper.ruleColorHex),
                accentColor: UIColor(hex: paper.marginLineColorHex),
                scale: scale
            )
        case .airmail:
            drawAirmailBorder(
                in: context,
                rect: rect,
                blueColor: UIColor(hex: paper.ruleColorHex),
                redColor: UIColor(hex: paper.marginLineColorHex),
                scale: scale
            )
        case .none:
            break
        }

        // Gentle edge warmth vignette for tactile paper authenticity.
        if paper.vignetteStrength > 0.001 {
            drawSoftEdgeVignette(
                in: context,
                rect: rect,
                strength: CGFloat(paper.vignetteStrength)
            )
        }

        context.restoreGState()
    }

    private static func drawLinedRules(
        in context: CGContext,
        rect: CGRect,
        lineHeight: CGFloat,
        topInset: CGFloat,
        leftMarginX: CGFloat,
        ruleColor: UIColor,
        marginColor: UIColor,
        scale: CGFloat
    ) {
        context.saveGState()
        context.setStrokeColor(ruleColor.cgColor)
        context.setLineWidth(0.75 * scale)

        var y = topInset + lineHeight * 0.82
        while y < rect.maxY - 12 * scale {
            context.move(to: CGPoint(x: rect.minX + 14 * scale, y: y))
            context.addLine(to: CGPoint(x: rect.maxX - 14 * scale, y: y))
            y += lineHeight
        }
        context.strokePath()

        // Vintage double left margin rule.
        context.setStrokeColor(marginColor.withAlphaComponent(0.55).cgColor)
        context.setLineWidth(0.75 * scale)
        let firstX = max(rect.minX + 18 * scale, leftMarginX - 10 * scale)
        context.move(to: CGPoint(x: firstX, y: rect.minY))
        context.addLine(to: CGPoint(x: firstX, y: rect.maxY))
        context.move(to: CGPoint(x: firstX + 2.5 * scale, y: rect.minY))
        context.addLine(to: CGPoint(x: firstX + 2.5 * scale, y: rect.maxY))
        context.strokePath()
        context.restoreGState()
    }

    private static func drawGridRules(
        in context: CGContext,
        rect: CGRect,
        step: CGFloat,
        ruleColor: UIColor,
        scale: CGFloat
    ) {
        context.saveGState()
        context.setStrokeColor(ruleColor.withAlphaComponent(0.55).cgColor)
        context.setLineWidth(0.5 * scale)

        var x = rect.minX + step
        while x < rect.maxX {
            context.move(to: CGPoint(x: x, y: rect.minY))
            context.addLine(to: CGPoint(x: x, y: rect.maxY))
            x += step
        }
        var y = rect.minY + step
        while y < rect.maxY {
            context.move(to: CGPoint(x: rect.minX, y: y))
            context.addLine(to: CGPoint(x: rect.maxX, y: y))
            y += step
        }
        context.strokePath()
        context.restoreGState()
    }

    private static func drawCottonLetterFrame(
        in context: CGContext,
        rect: CGRect,
        frameColor: UIColor,
        accentColor: UIColor,
        scale: CGFloat
    ) {
        let outerInset = 10 * scale
        let innerInset = 13.5 * scale
        guard rect.width > innerInset * 2.5, rect.height > innerInset * 2.5 else { return }

        context.saveGState()
        context.setStrokeColor(frameColor.withAlphaComponent(0.75).cgColor)
        context.setLineWidth(0.9 * scale)
        context.stroke(rect.insetBy(dx: outerInset, dy: outerInset))

        context.setStrokeColor(frameColor.withAlphaComponent(0.45).cgColor)
        context.setLineWidth(0.5 * scale)
        context.stroke(rect.insetBy(dx: innerInset, dy: innerInset))

        // Tiny editorial diamond crest centered along top rule
        let cx = rect.midX
        let cy = rect.minY + outerInset
        let d = 3.2 * scale
        context.setFillColor(accentColor.withAlphaComponent(0.7).cgColor)
        context.move(to: CGPoint(x: cx, y: cy - d))
        context.addLine(to: CGPoint(x: cx + d, y: cy))
        context.addLine(to: CGPoint(x: cx, y: cy + d))
        context.addLine(to: CGPoint(x: cx - d, y: cy))
        context.closePath()
        context.fillPath()
        context.restoreGState()
    }

    private static func drawAirmailBorder(
        in context: CGContext,
        rect: CGRect,
        blueColor: UIColor,
        redColor: UIColor,
        scale: CGFloat
    ) {
        let bandWidth = 5.5 * scale
        guard rect.width > bandWidth * 4, rect.height > bandWidth * 4 else { return }

        context.saveGState()
        // Clip strictly to the outer border band
        let outerPath = CGMutablePath()
        outerPath.addRect(rect)
        outerPath.addRect(rect.insetBy(dx: bandWidth, dy: bandWidth))
        context.addPath(outerPath)
        context.clip(using: .evenOdd)

        let stripeWidth = 10.0 * scale
        let stride = stripeWidth * 2.4
        let diagonalSpan = rect.width + rect.height
        var index = 0
        var offset: CGFloat = -rect.height
        while offset < diagonalSpan {
            let color = index.isMultiple(of: 2)
                ? redColor.withAlphaComponent(0.62)
                : blueColor.withAlphaComponent(0.62)
            context.setFillColor(color.cgColor)
            context.beginPath()
            context.move(to: CGPoint(x: rect.minX + offset, y: rect.minY))
            context.addLine(to: CGPoint(x: rect.minX + offset + stripeWidth, y: rect.minY))
            context.addLine(to: CGPoint(x: rect.minX + offset + stripeWidth + rect.height, y: rect.maxY))
            context.addLine(to: CGPoint(x: rect.minX + offset + rect.height, y: rect.maxY))
            context.closePath()
            context.fillPath()
            offset += stride
            index += 1
        }
        context.restoreGState()
    }

    private static func drawProceduralPaperGrain(
        in context: CGContext,
        rect: CGRect,
        opacity: CGFloat,
        seed: UInt64
    ) {
        guard opacity > 0.001, rect.width > 0, rect.height > 0 else { return }
        var rng = SplitMix64(seed: seed ^ 0x51A7_E93C_2210_9811)

        // Bounded speckle count for fast 60 FPS and crisp high-res exports.
        let areaFactor = min(1400, max(240, Int((rect.width * rect.height) / 1400.0)))
        let darkFiber = UIColor(hex: "#6B5A45").withAlphaComponent(opacity).cgColor
        let lightFiber = UIColor(hex: "#FFFFFF").withAlphaComponent(opacity * 0.7).cgColor

        context.saveGState()
        for idx in 0..<areaFactor {
            let x = rect.minX + CGFloat(rng.nextUnitDouble()) * rect.width
            let y = rect.minY + CGFloat(rng.nextUnitDouble()) * rect.height
            let w = CGFloat(0.8 + rng.nextUnitDouble() * 1.8)
            let h = CGFloat(0.6 + rng.nextUnitDouble() * 1.1)
            context.setFillColor(idx.isMultiple(of: 3) ? lightFiber : darkFiber)
            context.fill(CGRect(x: x, y: y, width: w, height: h))
        }
        context.restoreGState()
    }

    private static func drawSoftEdgeVignette(
        in context: CGContext,
        rect: CGRect,
        strength: CGFloat
    ) {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let centerColor = UIColor.clear.cgColor
        let edgeColor = UIColor(hex: "#8A7459").withAlphaComponent(strength).cgColor
        guard let gradient = CGGradient(
            colorsSpace: colorSpace,
            colors: [centerColor, edgeColor] as CFArray,
            locations: [0.68, 1.0]
        ) else { return }

        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = hypot(rect.width, rect.height) * 0.56
        context.drawRadialGradient(
            gradient,
            startCenter: center,
            startRadius: radius * 0.35,
            endCenter: center,
            endRadius: radius,
            options: [.drawsAfterEndLocation]
        )
    }
}

/// SwiftUI view wrapping `PaperRenderer` for live editor, thumbnails, and pickers.
struct PaperSurfaceView: View {
    @Environment(\.colorScheme) private var colorScheme

    let paper: PaperThemeManifest
    var lineHeight: CGFloat = 29
    var topInset: CGFloat = 28
    var leftMarginX: CGFloat = 28

    var body: some View {
        Canvas { canvasContext, size in
            canvasContext.withCGContext { cgContext in
                PaperRenderer.drawPaperBackground(
                    in: cgContext,
                    rect: CGRect(origin: .zero, size: size),
                    paper: paper,
                    lineHeight: lineHeight,
                    topInset: topInset,
                    leftMarginX: leftMarginX,
                    useDarkDeskAdaptation: colorScheme == .dark,
                    scale: 1.0
                )
            }
        }
    }
}
