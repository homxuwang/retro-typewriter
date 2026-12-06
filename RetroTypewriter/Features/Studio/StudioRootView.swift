import SwiftUI

/// Curated Studio / Asset Library showcasing all bundled stationery assets:
/// 3 Typewriters, 6 Papers, 5 Ink Ribbons, 3 Font Schemes, 4 Envelopes, 3 Wax Seals,
/// 6 Stamps, and 12 Decorative Stickers — with top-right navigation to Settings.
struct StudioRootView: View {
    let environment: AppEnvironment
    let router: AppRouter
    let onAppearanceChanged: (AppAppearance) -> Void

    @State private var selectedTypewriterID: String = "tw_classic_black"
    @State private var defaultPaperID: String = "paper_ivory_plain"
    @State private var defaultInkID: String = "ink_classic_black"
    @State private var defaultFontID: String = "font_classic_typewriter"
    @State private var showingTypewriterCarousel = false
    @State private var showingSettings = false
    @State private var showingProSheet = false

    private let catalog = ThemeCatalog.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                    studioHeader
                    if environment.entitlementService.status.tier != .pro {
                        studioProBanner
                    }
                    typewritersSection
                    papersSection
                    inksSection
                    fontsSection
                    correspondenceStationerySection
                    stampsSection
                    stickersSection
                }
                .padding(.horizontal, DesignTokens.Spacing.md)
                .padding(.top, DesignTokens.Spacing.sm)
                .padding(.bottom, DesignTokens.Spacing.xl)
                .frame(maxWidth: DesignTokens.Spacing.maxEditorialWidth)
                .frame(maxWidth: .infinity)
            }
            .background(DesignTokens.Colors.deskBackground.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(isPresented: $showingSettings) {
                SettingsView(
                    environment: environment,
                    router: router,
                    onAppearanceChanged: onAppearanceChanged
                )
            }
            .sheet(isPresented: $showingTypewriterCarousel) {
                TypewriterPickerSheet(
                    selectedTypewriterID: selectedTypewriterID,
                    soundEngine: environment.typewriterEngine.soundEngine,
                    hapticEngine: environment.typewriterEngine.hapticEngine,
                    entitlementService: environment.entitlementService
                ) { chosen in
                    selectedTypewriterID = chosen.id
                    persistDefaults()
                }
            }
            .sheet(isPresented: $showingProSheet) {
                ProUpgradeSheet(
                    entitlementService: environment.entitlementService,
                    hapticEngine: environment.typewriterEngine.hapticEngine
                )
            }
            .onAppear(perform: loadSettings)
            .onChange(of: router.dataRevision) { _, _ in
                loadSettings()
            }
        }
    }

    private var studioProBanner: some View {
        Button {
            showingProSheet = true
        } label: {
            HStack(spacing: DesignTokens.Spacing.sm) {
                VintageWaxSealView(
                    seal: catalog.waxSeal(id: "seal_antique_gold"),
                    size: 42
                )
                VStack(alignment: .leading, spacing: 2) {
                    Text("pro.banner.title")
                        .font(DesignTokens.Typography.editorialSubhead)
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                    Text("pro.banner.subtitle")
                        .font(DesignTokens.Typography.uiCaption)
                        .foregroundStyle(DesignTokens.Colors.secondaryText)
                        .lineLimit(2)
                }
                Spacer()
                Text(environment.entitlementService.proProductDisplayPrice)
                    .font(DesignTokens.Typography.monoCaption)
                    .foregroundStyle(DesignTokens.Colors.paperIvory)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(DesignTokens.Colors.vintageBurgundy))
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                    .fill(DesignTokens.Colors.surfaceElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                            .stroke(DesignTokens.Colors.vintageBurgundy.opacity(0.35), lineWidth: 1)
                    )
            )
            .analogPaperShadow()
        }
        .buttonStyle(.plain)
    }

    // MARK: - Header

    private var studioHeader: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text("tab.studio")
                    .font(DesignTokens.Typography.editorialDisplay)
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                Text("studio.subtitle")
                    .font(DesignTokens.Typography.uiCaption)
                    .foregroundStyle(DesignTokens.Colors.secondaryText)
            }

            Spacer()

            Button {
                showingSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                    .frame(width: 40, height: 40)
                    .background(
                        Circle()
                            .fill(DesignTokens.Colors.surfaceElevated)
                            .overlay(
                                Circle()
                                    .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8)
                            )
                    )
            }
            .buttonStyle(.plain)
            .frame(minWidth: 44, minHeight: 44)
            .accessibilityLabel(Text("settings.title"))
            .accessibilityIdentifier("studio.settings")
        }
    }

    // MARK: - 1. My Typewriters (3)

    private var typewritersSection: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            HStack {
                sectionTitle(key: "studio.section.typewriters", count: catalog.typewriters.count)
                Spacer()
                Button {
                    showingTypewriterCarousel = true
                } label: {
                    HStack(spacing: 4) {
                        Text("studio.action.browse_all")
                            .font(DesignTokens.Typography.uiCaption.weight(.medium))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundStyle(DesignTokens.Colors.warmBrown)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("studio.browseTypewriters")
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: DesignTokens.Spacing.sm) {
                    ForEach(catalog.typewriters) { tw in
                        typewriterCard(tw)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func typewriterCard(_ tw: TypewriterThemeManifest) -> some View {
        let isSelected = tw.id == selectedTypewriterID
        let isLocked = !environment.entitlementService.canUseAsset(tw)
        return VStack(alignment: .leading, spacing: 10) {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(hex: tw.chassisHighlightHex),
                                Color(hex: tw.chassisPrimaryHex),
                                Color(hex: tw.chassisSecondaryHex)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(height: 82)
                    .overlay(alignment: .top) {
                        Capsule()
                            .fill(Color(hex: tw.metalTrimHex).opacity(0.75))
                            .frame(height: 3)
                            .padding(.horizontal, 18)
                            .padding(.top, 10)
                    }
                    .overlay(alignment: .center) {
                        Rectangle()
                            .fill(Color(hex: tw.accentStripeHex))
                            .frame(height: 2)
                            .padding(.horizontal, 24)
                            .offset(y: -4)
                    }
                    .overlay(alignment: .bottom) {
                        HStack(spacing: 5) {
                            ForEach(0..<6, id: \.self) { _ in
                                RoundedRectangle(cornerRadius: tw.keycapStyle == .vintageRoundRing ? 7 : 3)
                                    .fill(Color(hex: tw.keycapFillHex))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: tw.keycapStyle == .vintageRoundRing ? 7 : 3)
                                            .stroke(Color(hex: tw.keycapRingHex), lineWidth: 1)
                                    )
                                    .frame(width: 13, height: 13)
                            }
                        }
                        .padding(.bottom, 12)
                    }

                if isLocked {
                    Text("PRO")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(DesignTokens.Colors.paperIvory)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(DesignTokens.Colors.vintageBurgundy))
                        .padding(6)
                }
            }

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(LocalizedStringKey(tw.localizedNameKey))
                        .font(DesignTokens.Typography.editorialSubhead)
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                        .lineLimit(1)
                    Text(
                        isLocked
                            ? String(localized: "pro.badge.collector")
                            : (isSelected ? String(localized: "typewriter.picker.active") : String(localized: "studio.tap_to_use"))
                    )
                    .font(DesignTokens.Typography.monoCaption)
                    .foregroundStyle(
                        isLocked
                            ? DesignTokens.Colors.vintageBurgundy
                            : (isSelected ? DesignTokens.Colors.sageAccent : DesignTokens.Colors.secondaryText)
                    )
                }

                Spacer()

                Button {
                    environment.typewriterEngine.soundEngine.playAuditionSequence(
                        pitchShiftCents: Float(tw.pitchShiftCents)
                    )
                    environment.typewriterEngine.hapticEngine.play(.keyStrike)
                } label: {
                    Image(systemName: "speaker.wave.2")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(DesignTokens.Colors.warmBrown)
                        .frame(width: 30, height: 30)
                        .background(
                            Circle()
                                .fill(DesignTokens.Colors.warmBrown.opacity(0.12))
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("typewriter.picker.audition"))
            }
        }
        .padding(12)
        .frame(width: 194)
        .background(
            RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                .fill(DesignTokens.Colors.surfaceElevated)
                .overlay(
                    RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                        .stroke(
                            isSelected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.hairlineDivider,
                            lineWidth: isSelected ? 1.8 : 0.8
                        )
                )
        )
        .analogPaperShadow()
        .onTapGesture {
            if isLocked {
                showingProSheet = true
            } else {
                selectedTypewriterID = tw.id
                persistDefaults()
                environment.typewriterEngine.soundEngine.play(.keyStrike, volumeScale: 0.9)
                environment.typewriterEngine.hapticEngine.play(.keyStrike)
            }
        }
    }

    // MARK: - 2. Papers

    private var papersSection: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            sectionTitle(key: "studio.section.papers", count: catalog.papers.count)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: DesignTokens.Spacing.sm) {
                    ForEach(catalog.papers) { paper in
                        let isSelected = paper.id == defaultPaperID
                        let isLocked = !environment.entitlementService.canUseAsset(paper)
                        Button {
                            if isLocked {
                                showingProSheet = true
                            } else {
                                defaultPaperID = paper.id
                                persistDefaults()
                            }
                        } label: {
                            VStack(spacing: 6) {
                                ZStack(alignment: .topTrailing) {
                                    PaperSurfaceView(paper: paper, lineHeight: 14, topInset: 10, leftMarginX: 12)
                                        .frame(width: 96, height: 74)
                                        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radii.paper))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: DesignTokens.Radii.paper)
                                                .stroke(
                                                    isSelected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.hairlineDivider,
                                                    lineWidth: isSelected ? 2 : 0.8
                                                )
                                        )
                                        .analogPaperShadow()

                                    if isLocked {
                                        Text("PRO")
                                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                                            .foregroundStyle(DesignTokens.Colors.paperIvory)
                                            .padding(.horizontal, 5)
                                            .padding(.vertical, 2)
                                            .background(Capsule().fill(DesignTokens.Colors.vintageBurgundy))
                                            .padding(4)
                                    }
                                }
                                Text(LocalizedStringKey(paper.localizedNameKey))
                                    .font(DesignTokens.Typography.uiCaption)
                                    .foregroundStyle(isSelected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.secondaryText)
                                    .lineLimit(1)
                            }
                            .frame(width: 98)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    // MARK: - 3. Ink Ribbons (5) with Live Sample Strip

    private var inksSection: some View {
        let activePaper = catalog.paper(id: defaultPaperID)
        let activeInk = catalog.ink(id: defaultInkID)
        let activeFont = catalog.fontScheme(id: defaultFontID)

        return VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            sectionTitle(key: "studio.section.inks", count: catalog.inks.count)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: DesignTokens.Spacing.sm) {
                    ForEach(catalog.inks) { ink in
                        let isSelected = ink.id == defaultInkID
                        Button {
                            defaultInkID = ink.id
                            persistDefaults()
                        } label: {
                            VStack(spacing: 5) {
                                Circle()
                                    .fill(Color(hex: ink.hexColor))
                                    .frame(width: 34, height: 34)
                                    .overlay(
                                        Circle()
                                            .stroke(isSelected ? DesignTokens.Colors.warmBrown : Color.clear, lineWidth: 2)
                                            .padding(-4)
                                    )
                                Text(LocalizedStringKey(ink.localizedNameKey))
                                    .font(DesignTokens.Typography.monoCaption)
                                    .foregroundStyle(isSelected ? DesignTokens.Colors.inkPrimaryUI : DesignTokens.Colors.secondaryText)
                            }
                            .padding(.vertical, 6)
                            .padding(.horizontal, 8)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Live Ink + Paper + Font Specimen Card
            ZStack(alignment: .leading) {
                PaperSurfaceView(paper: activePaper, lineHeight: 20, topInset: 14, leftMarginX: 16)
                    .frame(height: 62)
                    .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radii.paper))
                    .overlay(
                        RoundedRectangle(cornerRadius: DesignTokens.Radii.paper)
                            .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.7)
                    )

                Text("studio.ink.specimen")
                    .font(FontSchemeResolver.swiftUIFont(for: activeFont, scale: 0.88))
                    .foregroundStyle(Color(hex: activeInk.hexColor).opacity((activeInk.minOpacity + activeInk.maxOpacity) * 0.5))
                    .lineLimit(1)
                    .padding(.horizontal, 18)
            }
            .analogPaperShadow()
        }
    }

    // MARK: - 4. Font Schemes (3)

    private var fontsSection: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            sectionTitle(key: "studio.section.fonts", count: catalog.fonts.count)

            VStack(spacing: DesignTokens.Spacing.xs) {
                ForEach(catalog.fonts) { scheme in
                    let isSelected = scheme.id == defaultFontID
                    Button {
                        defaultFontID = scheme.id
                        persistDefaults()
                    } label: {
                        HStack(spacing: DesignTokens.Spacing.sm) {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 6) {
                                    Text(LocalizedStringKey(scheme.localizedNameKey))
                                        .font(DesignTokens.Typography.uiCallout.weight(.medium))
                                        .foregroundStyle(isSelected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.inkPrimaryUI)
                                    Text(scheme.license)
                                        .font(DesignTokens.Typography.monoCaption)
                                        .foregroundStyle(DesignTokens.Colors.mutedMetaText)
                                }
                                Text("Slow living, handwritten memories · 复古慢写一页好时光")
                                    .font(FontSchemeResolver.swiftUIFont(for: scheme, scale: 0.86))
                                    .foregroundStyle(DesignTokens.Colors.secondaryText)
                                    .lineLimit(1)
                            }
                            Spacer()
                            if isSelected {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(DesignTokens.Colors.warmBrown)
                            }
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                                .fill(DesignTokens.Colors.surfaceElevated)
                                .overlay(
                                    RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                                        .stroke(
                                            isSelected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.hairlineDivider,
                                            lineWidth: isSelected ? 1.6 : 0.8
                                        )
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - 5. Envelopes (4) & Wax Seals (3)

    private var correspondenceStationerySection: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            sectionTitle(
                key: "studio.section.envelopes_seals",
                count: catalog.envelopes.count + catalog.waxSeals.count
            )

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: DesignTokens.Spacing.sm) {
                    ForEach(catalog.envelopes) { env in
                        VStack(spacing: 6) {
                            VintageEnvelopeView(
                                envelope: env,
                                waxSeal: catalog.waxSeal(id: "seal_burgundy_rose"),
                                stamp: nil,
                                recipient: "",
                                isSealed: false
                            )
                            .frame(width: 112)
                            Text(LocalizedStringKey(env.localizedNameKey))
                                .font(DesignTokens.Typography.monoCaption)
                                .foregroundStyle(DesignTokens.Colors.secondaryText)
                        }
                    }

                    ForEach(catalog.waxSeals) { seal in
                        VStack(spacing: 6) {
                            VintageWaxSealView(seal: seal, size: 56)
                                .frame(width: 76, height: 74)
                                .background(
                                    RoundedRectangle(cornerRadius: DesignTokens.Radii.card)
                                        .fill(DesignTokens.Colors.surfaceElevated)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: DesignTokens.Radii.card)
                                                .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.7)
                                        )
                                )
                            Text(LocalizedStringKey(seal.localizedNameKey))
                                .font(DesignTokens.Typography.monoCaption)
                                .foregroundStyle(DesignTokens.Colors.secondaryText)
                        }
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    // MARK: - 6. Stamps (6)

    private var stampsSection: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            sectionTitle(key: "studio.section.stamps", count: catalog.stamps.count)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: DesignTokens.Spacing.sm) {
                    ForEach(catalog.stamps) { stamp in
                        VStack(spacing: 5) {
                            VintageStampView(stamp: stamp, width: 54)
                            Text(LocalizedStringKey(stamp.localizedNameKey))
                                .font(DesignTokens.Typography.monoCaption)
                                .foregroundStyle(DesignTokens.Colors.secondaryText)
                        }
                        .frame(width: 66)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    // MARK: - 7. Decorative Stickers (12)

    private var stickersSection: some View {
        let columns = [GridItem(.adaptive(minimum: 84), spacing: DesignTokens.Spacing.xs)]

        return VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            sectionTitle(key: "studio.section.stickers", count: catalog.stickers.count)

            LazyVGrid(columns: columns, spacing: DesignTokens.Spacing.xs) {
                ForEach(catalog.stickers) { sticker in
                    VStack(spacing: 5) {
                        VintageStickerView(sticker: sticker)
                            .aspectRatio(
                                CGFloat(sticker.baseWidth / max(1, sticker.baseHeight)),
                                contentMode: .fit
                            )
                            .frame(maxWidth: 56, maxHeight: 42)
                            .frame(height: 46)

                        Text(LocalizedStringKey(sticker.localizedNameKey))
                            .font(DesignTokens.Typography.monoCaption)
                            .foregroundStyle(DesignTokens.Colors.secondaryText)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 4)
                    .background(
                        RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                            .fill(DesignTokens.Colors.surfaceElevated)
                            .overlay(
                                RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                                    .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.7)
                            )
                    )
                }
            }
        }
    }

    private func sectionTitle(key: String, count: Int) -> some View {
        HStack(spacing: 6) {
            Text(LocalizedStringKey(key))
                .font(DesignTokens.Typography.editorialSubhead)
                .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
            Text("\(count)")
                .font(DesignTokens.Typography.monoCaption)
                .foregroundStyle(DesignTokens.Colors.mutedMetaText)
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(
                    Capsule()
                        .fill(DesignTokens.Colors.surfaceElevated)
                )
        }
    }

    // MARK: - Persistence

    private func loadSettings() {
        guard let settings = try? environment.documentRepository.fetchOrCreateSettings() else { return }
        selectedTypewriterID = settings.selectedTypewriterID
        defaultPaperID = settings.defaultPaperID
        defaultInkID = settings.defaultInkID
        defaultFontID = settings.defaultFontID
    }

    private func persistDefaults() {
        guard let settings = try? environment.documentRepository.fetchOrCreateSettings() else { return }
        settings.selectedTypewriterID = selectedTypewriterID
        settings.defaultPaperID = defaultPaperID
        settings.defaultInkID = defaultInkID
        settings.defaultFontID = defaultFontID
        environment.typewriterEngine.applySettings(settings)
        try? environment.documentRepository.save()
        router.notifyDataChanged()
    }
}
