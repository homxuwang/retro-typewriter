import Foundation

/// Central configuration-driven catalog for typewriters, papers, inks, fonts,
/// envelopes, wax seals, stamps, postmarks, letter templates, and postcard templates.
final class ThemeCatalog: Sendable {
    static let shared = ThemeCatalog(bundle: .main)

    let typewriters: [TypewriterThemeManifest]
    let papers: [PaperThemeManifest]
    let inks: [InkThemeManifest]
    let fonts: [FontSchemeManifest]
    let envelopes: [EnvelopeThemeManifest]
    let waxSeals: [WaxSealManifest]
    let stamps: [StampManifest]
    let postmarks: [PostmarkManifest]
    let stickers: [StickerManifest]
    let letterTemplates: [LetterTemplateManifest]
    let postcardTemplates: [PostcardTemplateManifest]

    init(bundle: Bundle = .main) {
        self.typewriters = Self.loadManifest(
            named: "typewriters",
            subdirectories: ["Themes"],
            in: bundle,
            fallback: [Self.fallbackClassicBlackTypewriter]
        )
        self.papers = Self.loadManifest(
            named: "papers",
            subdirectories: ["Themes"],
            in: bundle,
            fallback: [Self.fallbackIvoryPaper, Self.fallbackCreamLinedPaper]
        )
        self.inks = Self.loadManifest(
            named: "inks",
            subdirectories: ["Themes"],
            in: bundle,
            fallback: [Self.fallbackClassicBlackInk, Self.fallbackFadedBlackInk]
        )
        self.fonts = Self.loadManifest(
            named: "fonts",
            subdirectories: ["Themes"],
            in: bundle,
            fallback: [Self.fallbackClassicFont]
        )
        self.envelopes = Self.loadManifest(
            named: "envelopes",
            subdirectories: ["Themes"],
            in: bundle,
            fallback: [Self.fallbackKraftEnvelope]
        )
        self.waxSeals = Self.loadManifest(
            named: "wax_seals",
            subdirectories: ["Themes"],
            in: bundle,
            fallback: [Self.fallbackBurgundySeal]
        )
        self.stamps = Self.loadManifest(
            named: "stamps",
            subdirectories: ["Themes"],
            in: bundle,
            fallback: [Self.fallbackFernStamp]
        )
        self.postmarks = Self.loadManifest(
            named: "postmarks",
            subdirectories: ["Themes"],
            in: bundle,
            fallback: [Self.fallbackCirclePostmark]
        )
        self.stickers = Self.loadManifest(
            named: "stickers",
            subdirectories: ["Themes"],
            in: bundle,
            fallback: [Self.fallbackCreamTapeSticker]
        )
        self.letterTemplates = Self.loadManifest(
            named: "letter_templates",
            subdirectories: ["Templates"],
            in: bundle,
            fallback: [Self.fallbackBlankLetterTemplate]
        )
        self.postcardTemplates = Self.loadManifest(
            named: "postcard_templates",
            subdirectories: ["Templates"],
            in: bundle,
            fallback: [Self.fallbackClassicPostcardTemplate]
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

    func envelope(id: String) -> EnvelopeThemeManifest {
        envelopes.first(where: { $0.id == id }) ?? envelopes[0]
    }

    func waxSeal(id: String) -> WaxSealManifest {
        waxSeals.first(where: { $0.id == id }) ?? waxSeals[0]
    }

    func stamp(id: String) -> StampManifest {
        stamps.first(where: { $0.id == id }) ?? stamps[0]
    }

    func postmark(id: String) -> PostmarkManifest {
        postmarks.first(where: { $0.id == id }) ?? postmarks[0]
    }

    func sticker(id: String) -> StickerManifest {
        stickers.first(where: { $0.id == id }) ?? stickers[0]
    }

    func letterTemplate(id: String) -> LetterTemplateManifest {
        letterTemplates.first(where: { $0.id == id }) ?? letterTemplates[0]
    }

    func postcardTemplate(id: String) -> PostcardTemplateManifest {
        postcardTemplates.first(where: { $0.id == id }) ?? postcardTemplates[0]
    }

    private static func loadManifest<T: Decodable>(
        named name: String,
        subdirectories: [String],
        in bundle: Bundle,
        fallback: [T]
    ) -> [T] {
        var candidateURLs: [URL?] = subdirectories.map {
            bundle.url(forResource: name, withExtension: "json", subdirectory: $0)
        }
        candidateURLs.append(bundle.url(forResource: name, withExtension: "json"))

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

    private static let fallbackKraftEnvelope = EnvelopeThemeManifest(
        id: "env_kraft_classic",
        type: .envelope,
        localizedNameKey: "theme.envelope.kraft",
        version: "1.0.0",
        author: "Retro Typewriter Studio",
        license: "Original",
        isFree: true,
        isPro: false,
        minSchemaVersion: 1,
        bodyHex: "#D6C09F",
        flapHex: "#DFCCB0",
        liningHex: "#EFE4D0",
        strokeHex: "#B39B79",
        textHex: "#46392C"
    )

    private static let fallbackBurgundySeal = WaxSealManifest(
        id: "seal_burgundy_rose",
        type: .waxSeal,
        localizedNameKey: "theme.wax_seal.burgundy_rose",
        version: "1.0.0",
        author: "Retro Typewriter Studio",
        license: "Original",
        isFree: true,
        isPro: false,
        minSchemaVersion: 1,
        waxPrimaryHex: "#894D53",
        waxHighlightHex: "#A8666D",
        waxShadowHex: "#623237",
        emblem: .rose
    )

    private static let fallbackFernStamp = StampManifest(
        id: "stamp_botanical_fern",
        type: .stamp,
        localizedNameKey: "theme.stamp.fern",
        version: "1.0.0",
        author: "Retro Typewriter Studio",
        license: "Original",
        isFree: true,
        isPro: false,
        minSchemaVersion: 1,
        backgroundHex: "#EEF1E8",
        accentHex: "#6E826B",
        denomination: "12¢",
        artwork: .fern
    )

    private static let fallbackCirclePostmark = PostmarkManifest(
        id: "postmark_circle_waves",
        type: .postmark,
        localizedNameKey: "theme.postmark.circle_waves",
        version: "1.0.0",
        author: "Retro Typewriter Studio",
        license: "Original",
        isFree: true,
        isPro: false,
        minSchemaVersion: 1,
        style: .circleWaves,
        inkHex: "#4B443E"
    )

    private static let fallbackBlankLetterTemplate = LetterTemplateManifest(
        id: "tpl_blank",
        type: .letterTemplate,
        localizedNameKey: "template.letter.blank",
        subtitleKey: "template.letter.blank.sub",
        version: "1.0.0",
        author: "Retro Typewriter Studio",
        license: "Original",
        isFree: true,
        isPro: false,
        minSchemaVersion: 1,
        defaultPaperID: "paper_ivory_plain",
        defaultInkID: "ink_classic_black",
        defaultEnvelopeID: "env_ivory_cotton",
        defaultWaxSealID: "seal_burgundy_rose",
        defaultStampID: "stamp_vintage_camera",
        defaultSalutationKey: "",
        defaultSignatureKey: ""
    )

    private static let fallbackClassicPostcardTemplate = PostcardTemplateManifest(
        id: "pc_classic",
        type: .postcardTemplate,
        localizedNameKey: "template.postcard.classic",
        version: "1.0.0",
        author: "Retro Typewriter Studio",
        license: "Original",
        isFree: true,
        isPro: false,
        minSchemaVersion: 1,
        layoutStyle: .classicBorder,
        cardBackgroundHex: "#FFF9EE",
        captionColorHex: "#302D29",
        accentBorderHex: "#DFD4C1",
        defaultFilterID: "warm_film"
    )

    private static let fallbackCreamTapeSticker = StickerManifest(
        id: "sticker_tape_cream",
        type: .sticker,
        localizedNameKey: "theme.sticker.tape_cream",
        version: "1.0.0",
        author: "Retro Typewriter Studio",
        license: "Original",
        isFree: true,
        isPro: false,
        minSchemaVersion: 1,
        artwork: .tapeCream,
        primaryHex: "#E8DCC4",
        accentHex: "#CBB99B",
        baseWidth: 82.0,
        baseHeight: 28.0
    )
}
