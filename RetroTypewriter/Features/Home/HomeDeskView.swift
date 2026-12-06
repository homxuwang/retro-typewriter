import SwiftUI

/// Cozy private writing desk home screen (Section 7 & 14).
/// Warm editorial atmosphere rather than a dashboard or dense icon grid.
struct HomeDeskView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State var viewModel: HomeDeskViewModel
    let environment: AppEnvironment
    let router: AppRouter

    @State private var showingMoodPicker = false
    @State private var showingLetterTemplatePicker = false
    @State private var showingTypewriterPicker = false
    @State private var selectedJournalForDetail: Document?
    @State private var selectedLetterForPreview: Document?
    @State private var selectedPostcardForPreview: Document?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                    deskHeader
                    heroTypewriterDeskStage
                    quickStationeryEntries

                    if viewModel.writingPromptsEnabled {
                        writingPromptSlip
                    }

                    recentWorksShelf
                }
                .padding(.horizontal, DesignTokens.Spacing.md)
                .padding(.top, DesignTokens.Spacing.sm)
                .padding(.bottom, DesignTokens.Spacing.xl)
                .frame(maxWidth: DesignTokens.Spacing.maxEditorialWidth)
                .frame(maxWidth: .infinity)
            }
            .background(DesignTokens.Colors.deskBackground.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(item: $selectedJournalForDetail) { document in
                JournalDetailView(
                    document: document,
                    environment: environment,
                    router: router
                )
            }
            .navigationDestination(item: $selectedLetterForPreview) { document in
                LetterPreviewView(
                    document: document,
                    environment: environment,
                    router: router
                )
            }
            .navigationDestination(item: $selectedPostcardForPreview) { document in
                PostcardPreviewView(
                    document: document,
                    environment: environment,
                    router: router
                )
            }
            .sheet(isPresented: $showingLetterTemplatePicker) {
                LetterTemplatePickerView { template in
                    if let doc = viewModel.createLetter(from: template) {
                        router.presentEditor(for: doc)
                    }
                }
            }
            .sheet(isPresented: $showingTypewriterPicker) {
                TypewriterPickerSheet(
                    selectedTypewriterID: viewModel.selectedTypewriter.id,
                    soundEngine: environment.typewriterEngine.soundEngine,
                    hapticEngine: environment.typewriterEngine.hapticEngine,
                    entitlementService: environment.entitlementService
                ) { chosen in
                    viewModel.selectTypewriter(chosen)
                    environment.typewriterEngine.applyTypewriterTheme(chosen)
                    router.notifyDataChanged()
                }
            }
            .sheet(isPresented: $showingMoodPicker) {
                MoodPickerSheet(selectedMood: viewModel.todayMood) { mood in
                    viewModel.updateTodayMood(mood)
                    router.notifyDataChanged()
                }
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
            }
            .onAppear {
                viewModel.reload()
            }
            .onChange(of: router.dataRevision) { _, _ in
                viewModel.reload()
            }
        }
    }

    // MARK: - 1. Editorial Desk Header

    private var deskHeader: some View {
        HStack(alignment: .top, spacing: DesignTokens.Spacing.sm) {
            VStack(alignment: .leading, spacing: 4) {
                Text(viewModel.formattedTodayDate)
                    .font(DesignTokens.Typography.monoCaption)
                    .tracking(1.2)
                    .foregroundStyle(DesignTokens.Colors.secondaryText)

                Text(LocalizedStringKey(viewModel.timeGreetingKey))
                    .font(DesignTokens.Typography.editorialDisplay)
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
            }

            Spacer()

            Button {
                showingMoodPicker = true
            } label: {
                if let mood = viewModel.todayMood {
                    VStack(spacing: 3) {
                        MoodArtworkView(mood: mood, size: 32)
                        Text(LocalizedStringKey(mood.localizationKey))
                            .font(DesignTokens.Typography.monoCaption)
                            .foregroundStyle(DesignTokens.Colors.secondaryText)
                    }
                    .padding(6)
                } else {
                    VStack(spacing: 3) {
                        ZStack {
                            Circle()
                                .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                                .foregroundStyle(DesignTokens.Colors.warmBrown.opacity(0.65))
                                .frame(width: 34, height: 34)
                            Image(systemName: "plus")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(DesignTokens.Colors.warmBrown)
                        }
                        Text("home.mood.today")
                            .font(DesignTokens.Typography.monoCaption)
                            .foregroundStyle(DesignTokens.Colors.secondaryText)
                    }
                    .padding(6)
                }
            }
            .buttonStyle(.plain)
            .frame(minWidth: 48, minHeight: 48)
            .accessibilityLabel(Text("home.mood.today"))
        }
    }

    // MARK: - 2. Hero Typewriter Desk Stage (1-Tap Start Writing / Continue Last)

    private var heroTypewriterDeskStage: some View {
        VStack(spacing: 0) {
            // Peeking paper sheet loaded into the vintage typewriter
            ZStack(alignment: .topLeading) {
                PaperSurfaceView(
                    paper: viewModel.activePaper,
                    lineHeight: 20,
                    topInset: 24,
                    leftMarginX: 20
                )
                .frame(height: 118)
                .clipShape(
                    UnevenRoundedRectangle(
                        topLeadingRadius: DesignTokens.Radii.paper,
                        bottomLeadingRadius: 0,
                        bottomTrailingRadius: 0,
                        topTrailingRadius: DesignTokens.Radii.paper
                    )
                )
                .overlay(
                    UnevenRoundedRectangle(
                        topLeadingRadius: DesignTokens.Radii.paper,
                        bottomLeadingRadius: 0,
                        bottomTrailingRadius: 0,
                        topTrailingRadius: DesignTokens.Radii.paper
                    )
                    .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.7)
                )

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Button {
                            showingTypewriterPicker = true
                        } label: {
                            HStack(spacing: 5) {
                                Text(LocalizedStringKey(viewModel.selectedTypewriter.localizedNameKey))
                                    .font(DesignTokens.Typography.monoCaption)
                                    .tracking(1.1)
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.system(size: 9, weight: .semibold))
                            }
                            .foregroundStyle(DesignTokens.Colors.warmBrown)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text("typewriter.picker.title"))
                        .accessibilityIdentifier("home.typewriterBadge")

                        Spacer()
                        Circle()
                            .fill(DesignTokens.Colors.sageAccent)
                            .frame(width: 6, height: 6)
                    }

                    if let draft = viewModel.lastDraft, !draft.bodyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text(draft.title.isEmpty ? String(localized: "editor.title.placeholder") : draft.title)
                            .font(DesignTokens.Typography.editorialSubhead)
                            .foregroundStyle(DesignTokens.Colors.inkBlack)
                            .lineLimit(1)
                        Text(draft.bodyText)
                            .font(.custom("CourierPrime-Regular", size: 13))
                            .foregroundStyle(DesignTokens.Colors.inkBlack.opacity(0.75))
                            .lineLimit(2)
                    } else {
                        Text("home.desk.empty_paper")
                            .font(.custom("CourierPrime-Regular", size: 14))
                            .foregroundStyle(DesignTokens.Colors.inkBlack.opacity(0.60))
                            .padding(.top, 8)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
            }
            .padding(.horizontal, 18)

            // Compact baked-enamel typewriter top showcase bar
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(hex: viewModel.selectedTypewriter.chassisHighlightHex),
                                Color(hex: viewModel.selectedTypewriter.chassisPrimaryHex),
                                Color(hex: viewModel.selectedTypewriter.chassisSecondaryHex)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Color(hex: viewModel.selectedTypewriter.metalTrimHex).opacity(0.45), lineWidth: 0.8)
                    )
                    .shadow(color: DesignTokens.Colors.shadowTint.opacity(0.24), radius: 12, y: 6)

                VStack(spacing: DesignTokens.Spacing.sm) {
                    // Platen chrome trim strip
                    Capsule()
                        .fill(Color(hex: viewModel.selectedTypewriter.metalTrimHex).opacity(0.65))
                        .frame(height: 3)
                        .padding(.horizontal, 22)

                    HStack(spacing: DesignTokens.Spacing.sm) {
                        // Primary 1-tap CTA: Start Writing
                        Button {
                            if let doc = viewModel.createDocumentForEditing(type: .journal) {
                                router.presentEditor(for: doc)
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "pencil.line")
                                    .font(.system(size: 14, weight: .medium))
                                Text("home.action.start_writing")
                                    .font(DesignTokens.Typography.uiCallout.weight(.medium))
                            }
                            .foregroundStyle(DesignTokens.Colors.paperIvory)
                            .frame(maxWidth: .infinity, minHeight: 46)
                            .background(
                                RoundedRectangle(cornerRadius: DesignTokens.Radii.button, style: .continuous)
                                    .fill(DesignTokens.Colors.warmBrown)
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("home.startWriting")

                        // Continue Last Draft (when available)
                        if let draft = viewModel.lastDraft {
                            Button {
                                router.presentEditor(for: draft)
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "arrow.uturn.forward")
                                        .font(.system(size: 13, weight: .medium))
                                    Text("home.action.continue")
                                        .font(DesignTokens.Typography.uiCallout.weight(.medium))
                                }
                                .foregroundStyle(Color(hex: viewModel.selectedTypewriter.keycapLegendHex))
                                .frame(minHeight: 46)
                                .padding(.horizontal, 14)
                                .background(
                                    RoundedRectangle(cornerRadius: DesignTokens.Radii.button, style: .continuous)
                                        .fill(Color(hex: viewModel.selectedTypewriter.keycapFillHex))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: DesignTokens.Radii.button, style: .continuous)
                                                .stroke(Color(hex: viewModel.selectedTypewriter.metalTrimHex).opacity(0.45), lineWidth: 0.9)
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.vertical, 14)
            }
        }
    }

    // MARK: - 3. Quick Stationery Entry Cards (Journal / Letter / Postcard)

    private var quickStationeryEntries: some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            stationeryCard(
                titleKey: "home.entry.journal",
                subtitleKey: "home.entry.journal.sub",
                icon: "book.pages",
                accent: DesignTokens.Colors.sageAccent
            ) {
                if let doc = viewModel.createDocumentForEditing(type: .journal) {
                    router.presentEditor(for: doc)
                }
            }

            stationeryCard(
                titleKey: "home.entry.letter",
                subtitleKey: "home.entry.letter.sub",
                icon: "envelope.open",
                accent: DesignTokens.Colors.dustyRose
            ) {
                showingLetterTemplatePicker = true
            }

            stationeryCard(
                titleKey: "home.entry.postcard",
                subtitleKey: "home.entry.postcard.sub",
                icon: "photo.on.rectangle.angled",
                accent: DesignTokens.Colors.warmBrown
            ) {
                if let doc = viewModel.createDocumentForEditing(type: .postcard) {
                    router.presentEditor(for: doc)
                }
            }
        }
    }

    private func stationeryCard(
        titleKey: String,
        subtitleKey: String,
        icon: String,
        accent: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .light))
                    .foregroundStyle(accent)
                    .frame(width: 34, height: 34)
                    .background(
                        Circle()
                            .fill(accent.opacity(0.16))
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text(LocalizedStringKey(titleKey))
                        .font(DesignTokens.Typography.editorialSubhead)
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                        .lineLimit(1)

                    Text(LocalizedStringKey(subtitleKey))
                        .font(DesignTokens.Typography.uiCaption)
                        .foregroundStyle(DesignTokens.Colors.secondaryText)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(DesignTokens.Spacing.sm)
            .background(
                RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                    .fill(DesignTokens.Colors.surfaceElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                            .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8)
                    )
            )
            .analogPaperShadow()
        }
        .buttonStyle(.plain)
    }

    // MARK: - 4. Today's Writing Prompt Slip

    private var writingPromptSlip: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            HStack {
                Text("home.prompt.label")
                    .font(DesignTokens.Typography.monoCaption)
                    .tracking(1.3)
                    .foregroundStyle(DesignTokens.Colors.warmBrown)

                Spacer()

                Button {
                    viewModel.shufflePrompt()
                } label: {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 13))
                        .foregroundStyle(DesignTokens.Colors.secondaryText)
                        .frame(width: 34, height: 34)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("home.prompt.shuffle"))
            }

            Text(LocalizedStringKey(viewModel.currentPrompt.localizationKey))
                .font(DesignTokens.Typography.editorialTitle)
                .foregroundStyle(DesignTokens.Colors.inkBlack)

            Button {
                if let doc = viewModel.createDocumentForEditing(type: .journal, promptID: viewModel.currentPrompt.id) {
                    router.presentEditor(for: doc)
                }
            } label: {
                HStack(spacing: 5) {
                    Text("home.prompt.write_now")
                        .font(DesignTokens.Typography.uiCaption.weight(.medium))
                    Image(systemName: "arrow.right")
                        .font(.system(size: 11, weight: .semibold))
                }
                .foregroundStyle(DesignTokens.Colors.warmBrown)
                .padding(.vertical, 4)
            }
            .buttonStyle(.plain)
        }
        .padding(DesignTokens.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: DesignTokens.Radii.paper, style: .continuous)
                .fill(DesignTokens.Colors.paperIvory)
                .overlay(
                    RoundedRectangle(cornerRadius: DesignTokens.Radii.paper, style: .continuous)
                        .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8)
                )
        )
        .rotationEffect(.degrees(reduceMotion ? 0 : -0.45))
        .analogPaperShadow()
    }

    // MARK: - 5. Recent Works Horizontal Shelf

    private var recentWorksShelf: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            HStack {
                Text("home.recent.title")
                    .font(DesignTokens.Typography.editorialSubhead)
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

                Spacer()

                if !viewModel.recentDocuments.isEmpty {
                    Button {
                        router.selectedTab = .journal
                    } label: {
                        Text("home.recent.see_all")
                            .font(DesignTokens.Typography.uiCaption)
                            .foregroundStyle(DesignTokens.Colors.warmBrown)
                    }
                    .buttonStyle(.plain)
                }
            }

            if viewModel.recentDocuments.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("home.recent.empty.title")
                        .font(DesignTokens.Typography.editorialSubhead)
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                    Text("home.recent.empty.subtitle")
                        .font(DesignTokens.Typography.uiCaption)
                        .foregroundStyle(DesignTokens.Colors.secondaryText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(DesignTokens.Spacing.md)
                .background(
                    RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                        .fill(DesignTokens.Colors.surfaceElevated)
                        .overlay(
                            RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                                .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8)
                        )
                )
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: DesignTokens.Spacing.sm) {
                        ForEach(viewModel.recentDocuments, id: \.id) { doc in
                            Button {
                                switch doc.documentType {
                                case .journal:
                                    selectedJournalForDetail = doc
                                case .letter:
                                    selectedLetterForPreview = doc
                                case .postcard:
                                    selectedPostcardForPreview = doc
                                }
                            } label: {
                                recentDocumentCard(doc)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }

    private func recentDocumentCard(_ doc: Document) -> some View {
        let paper = ThemeCatalog.shared.paper(id: doc.paperID)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(shortDate(doc.documentDate))
                    .font(DesignTokens.Typography.monoCaption)
                    .foregroundStyle(DesignTokens.Colors.secondaryText)
                Spacer()
                if let mood = doc.journalMetadata?.mood {
                    MoodArtworkView(mood: mood, size: 18)
                } else if doc.isFavorite {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(DesignTokens.Colors.vintageBurgundy)
                }
            }

            Text(doc.title.isEmpty ? String(localized: "editor.title.placeholder") : doc.title)
                .font(DesignTokens.Typography.editorialSubhead)
                .foregroundStyle(DesignTokens.Colors.inkBlack)
                .lineLimit(1)

            Text(doc.bodyText.isEmpty ? String(localized: "editor.placeholder") : doc.bodyText)
                .font(.custom("CourierPrime-Regular", size: 12))
                .foregroundStyle(DesignTokens.Colors.inkBlack.opacity(0.74))
                .lineLimit(3)
                .multilineTextAlignment(.leading)

            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(width: 172, height: 144, alignment: .topLeading)
        .background(
            PaperSurfaceView(paper: paper, lineHeight: 16, topInset: 18, leftMarginX: 14)
                .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radii.paper))
        )
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokens.Radii.paper)
                .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.7)
        )
        .analogPaperShadow()
    }

    private func shortDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM dd"
        return formatter.string(from: date).uppercased()
    }
}
