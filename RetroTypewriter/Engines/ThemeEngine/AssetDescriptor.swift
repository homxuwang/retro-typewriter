import Foundation

enum AssetType: String, Codable, Sendable {
    case typewriter
    case paper
    case ink
    case font
    case envelope
    case waxSeal
    case stamp
    case postmark
    case sticker
    case soundPack
    case letterTemplate
    case postcardTemplate
}

enum AssetSource: String, Codable, Sendable {
    case bundled
    case onDemand
    case localPack
}

enum KeycapStyle: String, Codable, Sendable {
    case vintageRoundRing
    case midCenturyCushion
}

enum PaperRuleStyle: String, Codable, Sendable {
    case none
    case lined
    case grid
    case cottonFrame
    case airmail
}

protocol AssetDescriptorProtocol: Identifiable, Codable, Sendable {
    var id: String { get }
    var type: AssetType { get }
    var localizedNameKey: String { get }
    var version: String { get }
    var author: String { get }
    var license: String { get }
    var isFree: Bool { get }
    var isPro: Bool { get }
    var minSchemaVersion: Int { get }
}

struct TypewriterThemeManifest: AssetDescriptorProtocol, Equatable {
    let id: String
    let type: AssetType
    let localizedNameKey: String
    let version: String
    let author: String
    let license: String
    let isFree: Bool
    let isPro: Bool
    let minSchemaVersion: Int

    let chassisPrimaryHex: String
    let chassisSecondaryHex: String
    let chassisHighlightHex: String
    let metalTrimHex: String
    let platenHex: String
    let accentStripeHex: String
    let keycapStyle: KeycapStyle
    let keycapFillHex: String
    let keycapRingHex: String
    let keycapLegendHex: String
    let soundPackID: String
    let defaultPaperID: String
    let defaultInkID: String
    let strikeStiffness: Double
    let strikeDamping: Double
    let pitchShiftCents: Double
}

struct PaperThemeManifest: AssetDescriptorProtocol, Equatable {
    let id: String
    let type: AssetType
    let localizedNameKey: String
    let version: String
    let author: String
    let license: String
    let isFree: Bool
    let isPro: Bool
    let minSchemaVersion: Int

    let backgroundHex: String
    let darkModeBackgroundHex: String
    let ruleStyle: PaperRuleStyle
    let ruleColorHex: String
    let marginLineColorHex: String
    let grainOpacity: Double
    let vignetteStrength: Double
}

struct InkThemeManifest: AssetDescriptorProtocol, Equatable {
    let id: String
    let type: AssetType
    let localizedNameKey: String
    let version: String
    let author: String
    let license: String
    let isFree: Bool
    let isPro: Bool
    let minSchemaVersion: Int

    let hexColor: String
    let minOpacity: Double
    let maxOpacity: Double
    let verticalJitterAmplitude: Double
    let rotationJitterRadians: Double
    let doubleStrikeAlpha: Double
}

struct FontSchemeManifest: AssetDescriptorProtocol, Equatable {
    let id: String
    let type: AssetType
    let localizedNameKey: String
    let version: String
    let author: String
    let license: String
    let isFree: Bool
    let isPro: Bool
    let minSchemaVersion: Int

    let primaryLatinPostScriptName: String
    let fallbackLatinPostScriptName: String
    let cjkFallbackPostScriptNames: [String]
    let defaultPointSize: Double
    let lineSpacing: Double
}
