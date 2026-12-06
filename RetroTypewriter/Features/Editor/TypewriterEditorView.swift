import PhotosUI
import SwiftUI

/// Unified immersive typewriter editor shared across Journal, Letters, and Postcards.
/// Zero duplicate editors: document-type specifics are injected via slim contextual ribbons.
struct TypewriterEditorView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    @State var viewModel: TypewriterEditorViewModel
    let environment: AppEnvironment
    let router: AppRouter?
    var onClose: (() -> Void)? = nil

    @State private var showingSettingsSheet = false
    @State private var showingPagesSheet = false
    @State private var showingExportSheet = false
    @State private var showingMoodPicker = false
    @State private var showingTagsSheet = false
    @State private var showingDatePickerSheet = false
    @State private var showingEnvelopeSheet = false
    @State private var showingPostcardDetailsSheet = false
    @State private var showingStickerPicker = false
    @State private var showingLetterHeaderFields = true
    @State private var selectedPhotoItem: PhotosPickerItem?

    var body: some View {
        ZStack {
            DesignTokens.Colors.deskBackground
                .ignoresSafeArea()

            VStack(spacing: 0) {
                topEditorialBar
                    .padding(.horizontal, DesignTokens.Spacing.md)
                    .padding(.top, DesignTokens.Spacing.xs)
                    .padding(.bottom, DesignTokens.Spacing.xxs)

                if viewModel.isJournalDocument {
                    journalMetadataRibbon
                        .padding(.horizontal, DesignTokens.Spacing.md)
                        .padding(.bottom, DesignTokens.Spacing.xs)
                } else if viewModel.isLetterDocument {
                    letterMetadataRibbon
                        .padding(.horizontal, DesignTokens.Spacing.md)
                        .padding(.bottom, DesignTokens.Spacing.xs)
                } else if viewModel.isPostcardDocument {
                    postcardSideRibbon
                        .padding(.horizontal, DesignTokens.Spacing.md)
                        .padding(.bottom, DesignTokens.Spacing.xs)
                }

                if viewModel.isPostcardDocument && viewModel.editingPostcardFront {
                    PostcardFrontEditorPanel(viewModel: viewModel)
                } else {
                    // Paper Stage resting above the 2.5D mechanical typewriter platen
                    paperStage
                        .frame(maxWidth: DesignTokens.Spacing.maxEditorialWidth)
                        .padding(.horizontal, DesignTokens.Spacing.md)
                        .offset(
                            x: viewModel.engine.animationState.carriageShiftX,
                            y: viewModel.engine.animationState.paperInsertionOffsetY
                        )
                        .zIndex(1)

                    // 2.5D Layered Mechanical Typewriter Deck
                    TypewriterMachineView(
                        theme: viewModel.activeTypewriter,
                        animationState: viewModel.engine.animationState,
                        onCarriageReturnTap: {
                            viewModel.triggerCarriageReturn()
                        },
                        onSwitchKeyboardTap: {
                            viewModel.toggleKeyboardMode()
                        },
                        keyboardMode: viewModel.keyboardMode
                    )
                    .frame(maxWidth: DesignTokens.Spacing.maxEditorialWidth + 24)
                    .zIndex(2)
                }
            }
        }
        .sheet(isPresented: $showingSettingsSheet) {
            EditorSettingsSheet(viewModel: viewModel, environment: environment)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingPagesSheet) {
            SavedPagesSheet(viewModel: viewModel, reduceMotion: reduceMotion)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingExportSheet) {
            CorrespondenceExportSheet(document: viewModel.currentDocument, environment: environment)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingEnvelopeSheet) {
            if let router {
                EnvelopeCustomizationView(
                    document: viewModel.currentDocument,
                    environment: environment,
                    router: router,
                    onSealedAndRequestExport: {
                        showingEnvelopeSheet = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                            showingExportSheet = true
                        }
                    }
                )
            }
        }
        .sheet(isPresented: $showingPostcardDetailsSheet) {
            PostcardBackDetailsSheet(viewModel: viewModel)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingMoodPicker) {
            MoodPickerSheet(selectedMood: viewModel.mood) { chosen in
                viewModel.setMood(chosen)
            }
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingTagsSheet) {
            JournalTagsEditorSheet(
                tags: viewModel.tags,
                onAddTag: { viewModel.addTag($0) },
                onRemoveTag: { viewModel.removeTag($0) }
            )
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingDatePickerSheet) {
            JournalDatePickerSheet(
                date: viewModel.documentDate,
                onChangeDate: { viewModel.setDocumentDate($0) }
            )
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingStickerPicker) {
            StickerPickerSheet { chosen in
                viewModel.addSticker(assetID: chosen.id)
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .onChange(of: selectedPhotoItem) { _, newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self) {
                    await MainActor.run {
                        viewModel.addPhoto(imageData: data)
                        selectedPhotoItem = nil
                    }
                } else {
                    await MainActor.run {
                        selectedPhotoItem = nil
                    }
                }
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .inactive || newPhase == .background {
                viewModel.flushAutoSaveNow()
            }
        }
        .onAppear {
            viewModel.engine.triggerPaperLoad(reduceMotion: reduceMotion)
        }
    }

    // MARK: - Top Minimal Desk Bar

    private var topEditorialBar: some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            if let onClose {
                Button {
                    viewModel.textController.dismissKeyboard()
                    viewModel.flushAutoSaveNow()
                    onClose()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 13, weight: .semibold))
                        Text("editor.action.done")
                            .font(DesignTokens.Typography.uiCaption.weight(.medium))
                    }
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        Capsule()
                            .fill(DesignTokens.Colors.surfaceElevated)
                            .overlay(
                                Capsule()
                                    .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8)
                            )
                    )
                }
                .buttonStyle(.plain)
                .frame(minHeight: 44)
                .accessibilityIdentifier("editor.done")
            } else {
                Button {
                    viewModel.reloadSavedDocuments()
                    showingPagesSheet = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 14, weight: .medium))
                        Text("editor.action.pages")
                            .font(DesignTokens.Typography.uiCaption)
                    }
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        Capsule()
                            .fill(DesignTokens.Colors.surfaceElevated)
                            .overlay(
                                Capsule()
                                    .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8)
                            )
                    )
                }
                .buttonStyle(.plain)
                .frame(minHeight: 44)
            }

            Spacer()

            autoSaveBadge

            Spacer()

            HStack(spacing: 6) {
                if viewModel.isLetterDocument && router != nil {
                    Button {
                        viewModel.textController.dismissKeyboard()
                        viewModel.flushAutoSaveNow()
                        showingEnvelopeSheet = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "seal.fill")
                                .font(.system(size: 12))
                            Text("letters.action.seal_short")
                                .font(DesignTokens.Typography.uiCaption.weight(.medium))
                        }
                        .foregroundStyle(DesignTokens.Colors.paperIvory)
                        .padding(.horizontal, 10)
                        .frame(height: 36)
                        .background(Capsule().fill(DesignTokens.Colors.vintageBurgundy))
                    }
                    .buttonStyle(.plain)
                } else {
                    Button {
                        viewModel.toggleFavorite()
                    } label: {
                        Image(systemName: viewModel.isFavorite ? "heart.fill" : "heart")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(viewModel.isFavorite ? DesignTokens.Colors.vintageBurgundy : DesignTokens.Colors.inkPrimaryUI)
                            .frame(width: 36, height: 36)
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
                    .accessibilityLabel(Text("journal.action.favorite"))
                }

                Button {
                    showingStickerPicker = true
                } label: {
                    Image(systemName: "sparkles.rectangle.stack")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                        .frame(width: 36, height: 36)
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
                .accessibilityLabel(Text("sticker.picker.title"))
                .accessibilityIdentifier("editor.stickers")

                Button {
                    showingSettingsSheet = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                        .frame(width: 36, height: 36)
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
                .accessibilityLabel(Text("editor.action.customize"))
                .accessibilityIdentifier("editor.customize")

                Button {
                    viewModel.textController.dismissKeyboard()
                    viewModel.flushAutoSaveNow()
                    showingExportSheet = true
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(DesignTokens.Colors.paperIvory)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(DesignTokens.Colors.warmBrown))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("editor.action.export"))
                .accessibilityIdentifier("editor.export")
            }
        }
    }

    // MARK: - Contextual Ribbons (Journal / Letter / Postcard)

    private var journalMetadataRibbon: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: DesignTokens.Spacing.xs) {
                Button {
                    showingMoodPicker = true
                } label: {
                    if let mood = viewModel.mood {
                        MoodBadgeView(mood: mood)
                    } else {
                        ribbonPill(icon: "sparkles", labelKey: "journal.meta.mood")
                    }
                }
                .buttonStyle(.plain)

                Menu {
                    ForEach(WeatherType.allCases, id: \.self) { weather in
                        Button {
                            viewModel.setWeather(weather)
                        } label: {
                            Text(LocalizedStringKey(weather.localizationKey))
                        }
                    }
                    if viewModel.weather != nil {
                        Divider()
                        Button(role: .destructive) {
                            viewModel.setWeather(nil)
                        } label: {
                            Text("mood.action.clear")
                        }
                    }
                } label: {
                    if let weather = viewModel.weather {
                        WeatherBadgeView(weather: weather)
                    } else {
                        ribbonPill(icon: "cloud.sun", labelKey: "journal.meta.weather")
                    }
                }

                Button {
                    showingDatePickerSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "calendar").font(.system(size: 11))
                        Text(formattedShortDate).font(DesignTokens.Typography.monoCaption)
                    }
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(DesignTokens.Colors.surfaceElevated)
                            .overlay(Capsule().stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8))
                    )
                }
                .buttonStyle(.plain)

                Button {
                    showingTagsSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "tag").font(.system(size: 11))
                        if viewModel.tags.isEmpty {
                            Text("journal.meta.tags").font(DesignTokens.Typography.uiCaption)
                        } else {
                            Text("#\(viewModel.tags.count)").font(DesignTokens.Typography.monoCaption)
                        }
                    }
                    .foregroundStyle(viewModel.tags.isEmpty ? DesignTokens.Colors.secondaryText : DesignTokens.Colors.warmBrown)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(DesignTokens.Colors.surfaceElevated)
                            .overlay(Capsule().stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8))
                    )
                }
                .buttonStyle(.plain)

                let photoCount = viewModel.attachments.count
                PhotosPicker(selection: $selectedPhotoItem, matching: .images, photoLibrary: .shared()) {
                    HStack(spacing: 4) {
                        Image(systemName: "photo").font(.system(size: 11))
                        if photoCount == 0 {
                            Text("journal.meta.photo").font(DesignTokens.Typography.uiCaption)
                        } else {
                            Text("\(photoCount)").font(DesignTokens.Typography.monoCaption)
                        }
                    }
                    .foregroundStyle(photoCount == 0 ? DesignTokens.Colors.secondaryText : DesignTokens.Colors.sageAccent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(DesignTokens.Colors.surfaceElevated)
                            .overlay(Capsule().stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8))
                    )
                }
            }
            .padding(.vertical, 2)
        }
        .frame(maxWidth: DesignTokens.Spacing.maxEditorialWidth)
    }

    private var letterMetadataRibbon: some View {
        VStack(spacing: DesignTokens.Spacing.xs) {
            HStack {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showingLetterHeaderFields.toggle()
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: showingLetterHeaderFields ? "chevron.up" : "chevron.down")
                            .font(.system(size: 10, weight: .semibold))
                        Text("letters.editor.addressing")
                            .font(DesignTokens.Typography.uiCaption)
                    }
                    .foregroundStyle(DesignTokens.Colors.warmBrown)
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    showingDatePickerSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "calendar").font(.system(size: 11))
                        Text(formattedShortDate).font(DesignTokens.Typography.monoCaption)
                    }
                    .foregroundStyle(DesignTokens.Colors.secondaryText)
                }
                .buttonStyle(.plain)
            }

            if showingLetterHeaderFields {
                VStack(spacing: 6) {
                    HStack(spacing: DesignTokens.Spacing.xs) {
                        TextField(
                            String(localized: "letters.field.recipient"),
                            text: Binding(
                                get: { viewModel.letterRecipient },
                                set: { viewModel.setLetterRecipient($0) }
                            )
                        )
                        .font(DesignTokens.Typography.uiCaption)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(compactFieldBG)

                        TextField(
                            String(localized: "letters.field.sender"),
                            text: Binding(
                                get: { viewModel.letterSender },
                                set: { viewModel.setLetterSender($0) }
                            )
                        )
                        .font(DesignTokens.Typography.uiCaption)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(compactFieldBG)
                    }

                    TextField(
                        String(localized: "letters.field.signature"),
                        text: Binding(
                            get: { viewModel.letterSignature },
                            set: { viewModel.setLetterSignature($0) }
                        )
                    )
                    .font(DesignTokens.Typography.uiCaption)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(compactFieldBG)
                }
            }
        }
        .frame(maxWidth: DesignTokens.Spacing.maxEditorialWidth)
    }

    private var postcardSideRibbon: some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            Picker("", selection: $viewModel.editingPostcardFront) {
                Text("postcard.side.front").tag(true)
                Text("postcard.side.back").tag(false)
            }
            .pickerStyle(.segmented)

            if !viewModel.editingPostcardFront {
                Button {
                    showingPostcardDetailsSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "stamp")
                            .font(.system(size: 12))
                        Text("postcard.back.stamp_address")
                            .font(DesignTokens.Typography.uiCaption)
                    }
                    .foregroundStyle(DesignTokens.Colors.warmBrown)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(
                        Capsule()
                            .fill(DesignTokens.Colors.surfaceElevated)
                            .overlay(Capsule().stroke(DesignTokens.Colors.warmBrown.opacity(0.4), lineWidth: 0.8))
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: DesignTokens.Spacing.maxEditorialWidth)
    }

    private var compactFieldBG: some View {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(DesignTokens.Colors.surfaceElevated)
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.7)
            )
    }

    private func ribbonPill(icon: String, labelKey: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 11))
            Text(LocalizedStringKey(labelKey)).font(DesignTokens.Typography.uiCaption)
        }
        .foregroundStyle(DesignTokens.Colors.secondaryText)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(DesignTokens.Colors.surfaceElevated)
                .overlay(Capsule().stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8))
        )
    }

    private var autoSaveBadge: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(statusDotColor)
                .frame(width: 6, height: 6)

            Group {
                switch viewModel.autoSaveState {
                case .saving: Text("editor.status.saving")
                case .failed: Text("editor.status.error")
                case .idle, .saved: Text("editor.status.saved")
                }
            }
            .font(DesignTokens.Typography.monoCaption)
            .foregroundStyle(DesignTokens.Colors.secondaryText)

            if viewModel.realisticModeEnabled {
                Text("•").foregroundStyle(DesignTokens.Colors.mutedMetaText)
                Image(systemName: "lock.fill")
                    .font(.system(size: 9))
                    .foregroundStyle(DesignTokens.Colors.vintageBurgundy)
            }
        }
    }

    private var statusDotColor: Color {
        switch viewModel.autoSaveState {
        case .saving: return DesignTokens.Colors.warmBrown
        case .failed: return DesignTokens.Colors.destructiveRust
        case .idle, .saved: return DesignTokens.Colors.sageAccent
        }
    }

    // MARK: - Paper Stage (Unified Across Journal, Letter & Postcard Back)

    private var paperStage: some View {
        let lineHeight = FontSchemeResolver.lineHeightStep(for: viewModel.activeFont)

        return ZStack(alignment: .topLeading) {
            PaperSurfaceView(
                paper: viewModel.activePaper,
                lineHeight: lineHeight,
                topInset: 72,
                leftMarginX: 26
            )

            VStack(spacing: 0) {
                if viewModel.isPostcardDocument {
                    // Compact postcard back stamp + recipient summary header
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("POST CARD · BACK")
                                .font(DesignTokens.Typography.monoCaption)
                                .tracking(1.3)
                                .foregroundStyle(Color(hex: viewModel.activeInk.hexColor).opacity(0.55))
                            if !viewModel.postcardRecipient.isEmpty {
                                Text("To: \(viewModel.postcardRecipient)")
                                    .font(DesignTokens.Typography.uiCaption)
                                    .foregroundStyle(Color(hex: viewModel.activeInk.hexColor).opacity(0.8))
                            }
                        }
                        Spacer()
                        VintageStampView(
                            stamp: ThemeCatalog.shared.stamp(id: viewModel.postcardStampID),
                            width: 34
                        )
                    }
                    .padding(.horizontal, 26)
                    .padding(.top, 14)
                    .padding(.bottom, 8)
                } else {
                    // Editorial header: title + date stamp
                    HStack(alignment: .firstTextBaseline) {
                        TextField(
                            String(localized: "editor.title.placeholder"),
                            text: Binding(
                                get: { viewModel.titleText },
                                set: { viewModel.onTitleChanged($0) }
                            )
                        )
                        .font(DesignTokens.Typography.editorialSubhead)
                        .foregroundStyle(Color(hex: viewModel.activeInk.hexColor))
                        .tint(Color(hex: viewModel.activeInk.hexColor))

                        Spacer(minLength: 8)

                        Text(formattedDocumentDate)
                            .font(DesignTokens.Typography.monoCaption)
                            .tracking(1.0)
                            .foregroundStyle(Color(hex: viewModel.activeInk.hexColor).opacity(0.55))
                    }
                    .padding(.horizontal, 26)
                    .padding(.top, 18)
                    .padding(.bottom, 10)
                }

                Rectangle()
                    .fill(Color(hex: viewModel.activePaper.ruleColorHex).opacity(0.75))
                    .frame(height: 0.7)
                    .padding(.horizontal, 26)

                if let prompt = viewModel.activePrompt {
                    HStack(spacing: 6) {
                        Image(systemName: "quote.opening")
                            .font(.system(size: 10))
                            .foregroundStyle(DesignTokens.Colors.warmBrown.opacity(0.7))
                        Text(LocalizedStringKey(prompt.localizationKey))
                            .font(DesignTokens.Typography.uiCaption.italic())
                            .foregroundStyle(Color(hex: viewModel.activeInk.hexColor).opacity(0.62))
                        Spacer()
                    }
                    .padding(.horizontal, 26)
                    .padding(.top, 10)
                }

                if viewModel.isJournalDocument && !viewModel.attachments.isEmpty {
                    attachedPhotoStrip
                        .padding(.top, 10)
                }

                ZStack(alignment: .topLeading) {
                    if viewModel.bodyText.isEmpty {
                        Text("editor.placeholder")
                            .font(FontSchemeResolver.swiftUIFont(for: viewModel.activeFont))
                            .foregroundStyle(Color(hex: viewModel.activeInk.hexColor).opacity(0.32))
                            .padding(.horizontal, 26)
                            .padding(.top, 26)
                            .allowsHitTesting(false)
                    }

                    TypewriterTextView(
                        text: Binding(
                            get: { viewModel.bodyText },
                            set: { viewModel.onBodyTextChanged($0) }
                        ),
                        renderSeed: viewModel.currentDocument.unsignedRenderSeed,
                        typewriterTheme: viewModel.activeTypewriter,
                        inkTheme: viewModel.activeInk,
                        fontScheme: viewModel.activeFont,
                        keyboardMode: viewModel.keyboardMode,
                        realisticModeEnabled: viewModel.realisticModeEnabled,
                        controller: viewModel.textController,
                        onInputEvents: { events in
                            viewModel.handleInputEvents(events, reduceMotion: reduceMotion)
                        },
                        onRequestSystemKeyboard: {
                            viewModel.switchToSystemKeyboard()
                        }
                    )
                }
            }

            StickerCanvasOverlay(
                placements: viewModel.decorationSnapshots,
                pageIndex: viewModel.isPostcardDocument ? 1 : 0,
                isInteractive: true,
                onUpdate: { id, nx, ny, scale, rot in
                    viewModel.updateDecoration(id: id, normalizedX: nx, normalizedY: ny, scale: scale, rotation: rot)
                },
                onDelete: { id in
                    viewModel.removeDecoration(id: id)
                }
            )
        }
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
            .stroke(DesignTokens.Colors.hairlineDivider.opacity(0.65), lineWidth: 0.6)
        )
        .analogPaperShadow()
    }

    private var attachedPhotoStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: DesignTokens.Spacing.sm) {
                ForEach(viewModel.attachments, id: \.id) { attachment in
                    ZStack(alignment: .topTrailing) {
                        if let uiImage = viewModel.thumbnailImage(for: attachment) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 66, height: 66)
                                .clipped()
                                .padding(4)
                                .padding(.bottom, 8)
                                .background(Color.white)
                                .clipShape(RoundedRectangle(cornerRadius: 2))
                                .shadow(color: DesignTokens.Colors.shadowTint.opacity(0.14), radius: 4, y: 2)
                        }

                        Button {
                            viewModel.removePhoto(attachment)
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 16))
                                .foregroundStyle(DesignTokens.Colors.inkBlack.opacity(0.85))
                                .background(Circle().fill(Color.white))
                        }
                        .offset(x: 4, y: -4)
                        .accessibilityLabel(Text("editor.action.delete"))
                    }
                    .padding(.vertical, 4)
                }
            }
            .padding(.horizontal, 26)
        }
    }

    private var formattedDocumentDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM dd, yyyy"
        return formatter.string(from: viewModel.documentDate).uppercased()
    }

    private var formattedShortDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM/dd"
        return formatter.string(from: viewModel.documentDate)
    }
}

/// Sheet for customizing Postcard Back stamp, dynamic date postmark, recipient, and address lines.
private struct PostcardBackDetailsSheet: View {
    @Environment(\.dismiss) private var dismiss
    let viewModel: TypewriterEditorViewModel
    private let catalog = ThemeCatalog.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                    Text("letters.envelope.tab.stamp")
                        .font(DesignTokens.Typography.editorialSubhead)
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: DesignTokens.Spacing.sm) {
                            ForEach(catalog.stamps) { stamp in
                                let selected = stamp.id == viewModel.postcardStampID
                                Button {
                                    viewModel.setPostcardStamp(stamp.id)
                                } label: {
                                    VStack(spacing: 4) {
                                        VintageStampView(stamp: stamp, width: 52)
                                            .padding(4)
                                            .background(
                                                RoundedRectangle(cornerRadius: 6)
                                                    .stroke(selected ? DesignTokens.Colors.warmBrown : Color.clear, lineWidth: 2)
                                            )
                                        Text(LocalizedStringKey(stamp.localizedNameKey))
                                            .font(DesignTokens.Typography.monoCaption)
                                            .foregroundStyle(selected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.secondaryText)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Text("postcard.back.postmark")
                        .font(DesignTokens.Typography.editorialSubhead)
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: DesignTokens.Spacing.sm) {
                            ForEach(catalog.postmarks) { pm in
                                let selected = pm.id == viewModel.postcardPostmarkID
                                Button {
                                    viewModel.setPostcardPostmark(pm.id)
                                } label: {
                                    VStack(spacing: 4) {
                                        VintagePostmarkView(postmark: pm, date: viewModel.documentDate, location: viewModel.postcardLocation, width: 100, height: 48)
                                            .padding(6)
                                            .background(
                                                RoundedRectangle(cornerRadius: 8)
                                                    .fill(DesignTokens.Colors.surfaceElevated)
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 8)
                                                            .stroke(selected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.hairlineDivider, lineWidth: selected ? 2 : 0.8)
                                                    )
                                            )
                                        Text(LocalizedStringKey(pm.localizedNameKey))
                                            .font(DesignTokens.Typography.monoCaption)
                                            .foregroundStyle(selected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.secondaryText)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Text("postcard.back.recipient_section")
                        .font(DesignTokens.Typography.editorialSubhead)
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

                    TextField(
                        String(localized: "letters.field.recipient"),
                        text: Binding(
                            get: { viewModel.postcardRecipient },
                            set: { viewModel.setPostcardRecipient($0) }
                        )
                    )
                    .font(DesignTokens.Typography.uiBody)
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: DesignTokens.Radii.card)
                            .fill(DesignTokens.Colors.surfaceElevated)
                            .overlay(RoundedRectangle(cornerRadius: DesignTokens.Radii.card).stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8))
                    )

                    TextField(
                        String(localized: "postcard.back.address_placeholder"),
                        text: Binding(
                            get: { viewModel.postcardAddress },
                            set: { viewModel.setPostcardAddress($0) }
                        ),
                        axis: .vertical
                    )
                    .lineLimit(3...4)
                    .font(DesignTokens.Typography.uiBody)
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: DesignTokens.Radii.card)
                            .fill(DesignTokens.Colors.surfaceElevated)
                            .overlay(RoundedRectangle(cornerRadius: DesignTokens.Radii.card).stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8))
                    )
                }
                .padding(DesignTokens.Spacing.md)
            }
            .background(DesignTokens.Colors.deskBackground)
            .navigationTitle(Text("postcard.back.stamp_address"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "editor.action.done")) {
                        dismiss()
                    }
                    .foregroundStyle(DesignTokens.Colors.warmBrown)
                }
            }
        }
    }
}
