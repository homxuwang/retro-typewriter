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

enum WaxSealEmblem: String, Codable, Sendable {
    case rose
    case crescentStar
    case leaf
}

enum StampArtworkKind: String, Codable, Sendable {
    case fern
    case lighthouse
    case crescent
    case coffee
    case camera
    case bird
}

enum PostmarkStyle: String, Codable, Sendable {
    case circleWaves
    case airmailRect
    case botanicalRing
}

enum PostcardLayoutStyle: String, Codable, Sendable {
    case classicBorder
    case polaroidCaption
    case botanicalDoubleFrame
    case minimalGallery
    case vintageFilm
}

struct EnvelopeThemeManifest: AssetDescriptorProtocol, Equatable {
    let id: String
    let type: AssetType
    let localizedNameKey: String
    let version: String
    let author: String
    let license: String
    let isFree: Bool
    let isPro: Bool
    let minSchemaVersion: Int

    let bodyHex: String
    let flapHex: String
    let liningHex: String
    let strokeHex: String
    let textHex: String
}

struct WaxSealManifest: AssetDescriptorProtocol, Equatable {
    let id: String
    let type: AssetType
    let localizedNameKey: String
    let version: String
    let author: String
    let license: String
    let isFree: Bool
    let isPro: Bool
    let minSchemaVersion: Int

    let waxPrimaryHex: String
    let waxHighlightHex: String
    let waxShadowHex: String
    let emblem: WaxSealEmblem
}

struct StampManifest: AssetDescriptorProtocol, Equatable {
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
    let accentHex: String
    let denomination: String
    let artwork: StampArtworkKind
}

struct PostmarkManifest: AssetDescriptorProtocol, Equatable {
    let id: String
    let type: AssetType
    let localizedNameKey: String
    let version: String
    let author: String
    let license: String
    let isFree: Bool
    let isPro: Bool
    let minSchemaVersion: Int

    let style: PostmarkStyle
    let inkHex: String
}

struct LetterTemplateManifest: AssetDescriptorProtocol, Equatable {
    let id: String
    let type: AssetType
    let localizedNameKey: String
    let subtitleKey: String
    let version: String
    let author: String
    let license: String
    let isFree: Bool
    let isPro: Bool
    let minSchemaVersion: Int

    let defaultPaperID: String
    let defaultInkID: String
    let defaultEnvelopeID: String
    let defaultWaxSealID: String
    let defaultStampID: String
    let defaultSalutationKey: String
    let defaultSignatureKey: String
}

struct PostcardTemplateManifest: AssetDescriptorProtocol, Equatable {
    let id: String
    let type: AssetType
    let localizedNameKey: String
    let version: String
    let author: String
    let license: String
    let isFree: Bool
    let isPro: Bool
    let minSchemaVersion: Int

    let layoutStyle: PostcardLayoutStyle
    let cardBackgroundHex: String
    let captionColorHex: String
    let accentBorderHex: String
    let defaultFilterID: String
}

enum StickerArtworkKind: String, Codable, CaseIterable, Sendable {
    case tapeCream
    case tapeSage
    case tapeRose
    case driedLavender
    case pressedLeaf
    case brassClip
    case vintageTicket
    case coffeeRing
    case tinyStars
    case waxHeart
    case dateLabel
    case sleepingCat
}

struct StickerManifest: AssetDescriptorProtocol, Equatable {
    let id: String
    let type: AssetType
    let localizedNameKey: String
    let version: String
    let author: String
    let license: String
    let isFree: Bool
    let isPro: Bool
    let minSchemaVersion: Int

    let artwork: StickerArtworkKind
    let primaryHex: String
    let accentHex: String
    let baseWidth: Double
    let baseHeight: Double
}

