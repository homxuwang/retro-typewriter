import Foundation

/// Central configuration-driven catalog for typewriters, papers, inks, and font schemes.
/// Loads bundled JSON manifests with deterministic built-in defaults for resilience.
final class ThemeCatalog: Sendable {
    static let shared = ThemeCatalog(bundle: .main)

    let typewriters: [TypewriterThemeManifest]
    let papers: [PaperThemeManifest]
    let inks: [InkThemeManifest]
    let fonts: [FontSchemeManifest]

    init(bundle: Bundle = .main) {
        self.typewriters = Self.loadManifest(
            named: "typewriters",
            in: bundle,
            fallback: [Self.fallbackClassicBlackTypewriter]
        )
        self.papers = Self.loadManifest(
            named: "papers",
            in: bundle,
            fallback: [Self.fallbackIvoryPaper, Self.fallbackCreamLinedPaper]
        )
        self.inks = Self.loadManifest(
            named: "inks",
            in: bundle,
            fallback: [Self.fallbackClassicBlackInk, Self.fallbackFadedBlackInk]
        )
        self.fonts = Self.loadManifest(
            named: "fonts",
            in: bundle,
            fallback: [Self.fallbackClassicFont]
        )
    }

    func typewriter(id: String) -> TypewriterThemeManifest {
        typewriters.first(where: { $0.id == id }) ?? typewriters[0]
    }

    func paper(id: String) -> PaperThemeManifest {
        papers.first(where: { $0.id == id }) ?? papers[0]
    }

    func ink(id: String) -> InkThemeManifest {
        inks.first(where: { $0.id == id }) ?? inks[0]
    }

    func fontScheme(id: String) -> FontSchemeManifest {
        fonts.first(where: { $0.id == id }) ?? fonts[0]
    }

    private static func loadManifest<T: Decodable>(
        named name: String,
        in bundle: Bundle,
        fallback: [T]
    ) -> [T] {
        let candidateURLs: [URL?] = [
            bundle.url(forResource: name, withExtension: "json", subdirectory: "Themes"),
            bundle.url(forResource: name, withExtension: "json")
        ]

        for case let url? in candidateURLs {
            if let data = try? Data(contentsOf: url),
               let decoded = try? JSONDecoder().decode([T].self, from: data),
               !decoded.isEmpty {
                return decoded
            }
        }
        return fallback
    }

    // MARK: - Built-in Deterministic Fallbacks

    private static let fallbackClassicBlackTypewriter = TypewriterThemeManifest(
        id: "tw_classic_black",
        type: .typewriter,
        localizedNameKey: "theme.typewriter.classic_black",
        version: "1.0.0",
        author: "Retro Typewriter Studio",
        license: "Original",
        isFree: true,
        isPro: false,
        minSchemaVersion: 1,
        chassisPrimaryHex: "#2A2827",
        chassisSecondaryHex: "#1C1A19",
        chassisHighlightHex: "#474340",
        metalTrimHex: "#C8C2B8",
        platenHex: "#201E1D",
        accentStripeHex: "#894D53",
        keycapStyle: .vintageRoundRing,
        keycapFillHex: "#242220",
        keycapRingHex: "#C7C1B7",
        keycapLegendHex: "#F5EFE3",
        soundPackID: "sound_classic_mechanical",
        defaultPaperID: "paper_ivory_plain",
        defaultInkID: "ink_classic_black",
        strikeStiffness: 520.0,
        strikeDamping: 28.0,
        pitchShiftCents: 0.0
    )

    private static let fallbackIvoryPaper = PaperThemeManifest(
        id: "paper_ivory_plain",
        type: .paper,
        localizedNameKey: "theme.paper.ivory_plain",
        version: "1.0.0",
        author: "Retro Typewriter Studio",
        license: "Original",
        isFree: true,
        isPro: false,
        minSchemaVersion: 1,
        backgroundHex: "#FFF9EE",
        darkModeBackgroundHex: "#EFE7D8",
        ruleStyle: .none,
        ruleColorHex: "#E4D7C1",
        marginLineColorHex: "#D7B4B4",
        grainOpacity: 0.06,
        vignetteStrength: 0.04
    )

    private static let fallbackCreamLinedPaper = PaperThemeManifest(
        id: "paper_cream_lined",
        type: .paper,
        localizedNameKey: "theme.paper.cream_lined",
        version: "1.0.0",
        author: "Retro Typewriter Studio",
        license: "Original",
        isFree: true,
        isPro: false,
        minSchemaVersion: 1,
        backgroundHex: "#FBF4E4",
        darkModeBackgroundHex: "#EAE1CF",
        ruleStyle: .lined,
        ruleColorHex: "#E4D7C1",
        marginLineColorHex: "#D9A8A8",
        grainOpacity: 0.07,
        vignetteStrength: 0.06
    )

    private static let fallbackClassicBlackInk = InkThemeManifest(
        id: "ink_classic_black",
        type: .ink,
        localizedNameKey: "theme.ink.classic_black",
        version: "1.0.0",
        author: "Retro Typewriter Studio",
        license: "Original",
        isFree: true,
        isPro: false,
        minSchemaVersion: 1,
        hexColor: "#2B2825",
        minOpacity: 0.86,
        maxOpacity: 0.96,
        verticalJitterAmplitude: 0.45,
        rotationJitterRadians: 0.014,
        doubleStrikeAlpha: 0.14
    )

    private static let fallbackFadedBlackInk = InkThemeManifest(
        id: "ink_faded_black",
        type: .ink,
        localizedNameKey: "theme.ink.faded_black",
        version: "1.0.0",
        author: "Retro Typewriter Studio",
        license: "Original",
        isFree: true,
        isPro: false,
        minSchemaVersion: 1,
        hexColor: "#4F4B46",
        minOpacity: 0.62,
        maxOpacity: 0.84,
        verticalJitterAmplitude: 0.55,
        rotationJitterRadians: 0.017,
        doubleStrikeAlpha: 0.18
    )

    private static let fallbackClassicFont = FontSchemeManifest(
        id: "font_classic_typewriter",
        type: .font,
        localizedNameKey: "theme.font.classic_typewriter",
        version: "1.0.0",
        author: "Quote-Unquote Apps / System CJK",
        license: "SIL OFL 1.1",
        isFree: true,
        isPro: false,
        minSchemaVersion: 1,
        primaryLatinPostScriptName: "CourierPrime-Regular",
        fallbackLatinPostScriptName: "CourierNewPSMT",
        cjkFallbackPostScriptNames: ["STSongti-SC-Regular", "SongtiSC-Regular", "PingFangSC-Regular"],
        defaultPointSize: 17.0,
        lineSpacing: 10.0
    )
}
