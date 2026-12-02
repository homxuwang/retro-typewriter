import SwiftUI
import UIKit

extension UIColor {
    /// Parses `#RRGGBB` or `#RRGGBBAA` hex strings deterministically in sRGB.
    convenience init(hex: String, alpha: CGFloat? = nil) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)

        let r, g, b, a: CGFloat
        switch cleaned.count {
        case 6:
            r = CGFloat((value & 0xFF0000) >> 16) / 255.0
            g = CGFloat((value & 0x00FF00) >> 8) / 255.0
            b = CGFloat(value & 0x0000FF) / 255.0
            a = alpha ?? 1.0
        case 8:
            r = CGFloat((value & 0xFF000000) >> 24) / 255.0
            g = CGFloat((value & 0x00FF0000) >> 16) / 255.0
            b = CGFloat((value & 0x0000FF00) >> 8) / 255.0
            a = alpha ?? (CGFloat(value & 0x000000FF) / 255.0)
        default:
            r = 0.188
            g = 0.176
            b = 0.161
            a = alpha ?? 1.0
        }
        self.init(red: r, green: g, blue: b, alpha: a)
    }

    static func adaptive(lightHex: String, darkHex: String) -> UIColor {
        UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark
                ? UIColor(hex: darkHex)
                : UIColor(hex: lightHex)
        }
    }
}

extension Color {
    init(hex: String, alpha: Double? = nil) {
        self.init(uiColor: UIColor(hex: hex, alpha: alpha.map { CGFloat($0) }))
    }

    static func adaptive(lightHex: String, darkHex: String) -> Color {
        Color(uiColor: .adaptive(lightHex: lightHex, darkHex: darkHex))
    }
}
