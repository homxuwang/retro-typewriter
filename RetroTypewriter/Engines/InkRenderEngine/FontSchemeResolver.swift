import CoreText
import SwiftUI
import UIKit

/// Resolves a `FontSchemeManifest` into a `UIFont` with explicit CJK cascade fallback
/// so mixed English + Simplified/Traditional Chinese text never shows missing-glyph boxes
/// and renders identically in both the live editor and offscreen exports.
enum FontSchemeResolver {
    static func resolveFont(for scheme: FontSchemeManifest, scale: CGFloat = 1.0) -> UIFont {
        let pointSize = CGFloat(scheme.defaultPointSize) * scale

        let primaryName: String
        if UIFont(name: scheme.primaryLatinPostScriptName, size: pointSize) != nil {
            primaryName = scheme.primaryLatinPostScriptName
        } else if UIFont(name: scheme.fallbackLatinPostScriptName, size: pointSize) != nil {
            primaryName = scheme.fallbackLatinPostScriptName
        } else {
            return UIFont.monospacedSystemFont(ofSize: pointSize, weight: .regular)
        }

        let cascadeDescriptors: [UIFontDescriptor] = scheme.cjkFallbackPostScriptNames.compactMap { name in
            guard UIFont(name: name, size: pointSize) != nil else { return nil }
            return UIFontDescriptor(name: name, size: pointSize)
        }

        var attributes: [UIFontDescriptor.AttributeName: Any] = [
            .name: primaryName
        ]
        if !cascadeDescriptors.isEmpty {
            attributes[.cascadeList] = cascadeDescriptors
        }

        let descriptor = UIFontDescriptor(fontAttributes: attributes)
        return UIFont(descriptor: descriptor, size: pointSize)
    }

    static func swiftUIFont(for scheme: FontSchemeManifest, scale: CGFloat = 1.0) -> Font {
        Font(resolveFont(for: scheme, scale: scale) as CTFont)
    }

    static func paragraphStyle(for scheme: FontSchemeManifest, scale: CGFloat = 1.0) -> NSParagraphStyle {
        let style = NSMutableParagraphStyle()
        style.lineSpacing = CGFloat(scheme.lineSpacing) * scale
        style.lineBreakMode = .byWordWrapping
        return style
    }

    static func lineHeightStep(for scheme: FontSchemeManifest, scale: CGFloat = 1.0) -> CGFloat {
        let font = resolveFont(for: scheme, scale: scale)
        return font.lineHeight + CGFloat(scheme.lineSpacing) * scale
    }
}
