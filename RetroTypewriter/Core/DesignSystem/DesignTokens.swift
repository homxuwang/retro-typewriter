import SwiftUI
import UIKit

/// Centralized design system tokens aligned with Docs/DESIGN_SYSTEM.md.
/// Business views must never hardcode palette colors, font sizes, or shadow styles.
enum DesignTokens {
    enum Colors {
        // Brand & Surface Adaptive Tokens
        static let deskBackground = Color.adaptive(lightHex: "#F6F0E6", darkHex: "#1C1917")
        static let surfaceElevated = Color.adaptive(lightHex: "#FFFDF8", darkHex: "#26221F")
        static let paperIvory = Color.adaptive(lightHex: "#FFF9EE", darkHex: "#EFE7D8")
        static let sageAccent = Color(hex: "#879783")
        static let dustyRose = Color(hex: "#C89999")
        static let warmBrown = Color.adaptive(lightHex: "#806754", darkHex: "#C8A891")
        static let vintageBurgundy = Color.adaptive(lightHex: "#894D53", darkHex: "#B86E75")
        static let inkPrimaryUI = Color.adaptive(lightHex: "#302D29", darkHex: "#EDE4D5")
        static let inkBlack = Color(hex: "#302D29")
        static let secondaryText = Color.adaptive(lightHex: "#6E6358", darkHex: "#A89E92")
        static let mutedMetaText = Color.adaptive(lightHex: "#8B8075", darkHex: "#8E857B")
        static let hairlineDivider = Color.adaptive(lightHex: "#E3D9C8", darkHex: "#38322D")
        static let destructiveRust = Color.adaptive(lightHex: "#A94438", darkHex: "#D1685C")
        static let shadowTint = Color(hex: "#302D29")
    }

    enum Typography {
        static let editorialDisplay = Font.system(.largeTitle, design: .serif)
        static let editorialTitle = Font.system(.title2, design: .serif)
        static let editorialSubhead = Font.system(.headline, design: .serif)
        static let uiBody = Font.system(.body, design: .default)
        static let uiCallout = Font.system(.callout, design: .default)
        static let uiCaption = Font.system(.caption, design: .default)
        static let monoMeta = Font.system(.footnote, design: .monospaced)
        static let monoCaption = Font.system(.caption2, design: .monospaced)
    }

    enum Spacing {
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 8
        static let sm: CGFloat = 12
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
        static let xxl: CGFloat = 48
        static let maxEditorialWidth: CGFloat = 680
    }

    enum Radii {
        static let paper: CGFloat = 3
        static let envelope: CGFloat = 7
        static let card: CGFloat = 12
        static let button: CGFloat = 12
        static let keycap: CGFloat = 8
    }

    enum Motion {
        static func keyPress(reduceMotion: Bool) -> Animation {
            reduceMotion
                ? .easeOut(duration: 0.06)
                : .interpolatingSpring(stiffness: 520, damping: 28)
        }

        static func carriageReturn(reduceMotion: Bool) -> Animation {
            reduceMotion
                ? .easeOut(duration: 0.12)
                : .spring(response: 0.28, dampingFraction: 0.82)
        }

        static func paperFeed(reduceMotion: Bool) -> Animation {
            reduceMotion
                ? .easeInOut(duration: 0.20)
                : .easeInOut(duration: 0.36)
        }
    }
}

struct AnalogPaperShadowModifier: ViewModifier {
    var lifted: Bool = false

    func body(content: Content) -> some View {
        if lifted {
            content
                .shadow(color: DesignTokens.Colors.shadowTint.opacity(0.14), radius: 24, x: 0, y: 12)
                .shadow(color: DesignTokens.Colors.shadowTint.opacity(0.08), radius: 4, x: 0, y: 2)
        } else {
            content
                .shadow(color: DesignTokens.Colors.shadowTint.opacity(0.07), radius: 16, x: 0, y: 6)
                .shadow(color: DesignTokens.Colors.shadowTint.opacity(0.08), radius: 2, x: 0, y: 1)
        }
    }
}

extension View {
    func analogPaperShadow(lifted: Bool = false) -> some View {
        modifier(AnalogPaperShadowModifier(lifted: lifted))
    }
}
