import PhotosUI
import SwiftUI

/// Unified immersive typewriter editor shared across Journal, Letters, and Postcards.
struct TypewriterEditorView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    @State var viewModel: TypewriterEditorViewModel
    var onClose: (() -> Void)? = nil

    @State private var showingSettingsSheet = false
    @State private var showingPagesSheet = false
    @State private var showingExportSheet = false
    @State private var showingMoodPicker = false
    @State private var showingTagsSheet = false
    @State private var showingDatePickerSheet = false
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
                }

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
        .sheet(isPresented: $showingSettingsSheet) {
            EditorSettingsSheet(viewModel: viewModel)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingPagesSheet) {
            SavedPagesSheet(
                viewModel: viewModel,
                reduceMotion: reduceMotion
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingExportSheet) {
            ExportPreviewSheet(viewModel: viewModel)
                .presentationDetents([.large])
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
                Button {
                    viewModel.toggleFavorite()
                } label: {
                    Image(systemName: viewModel.isFavorite ? "heart.fill" : "heart")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(viewModel.isFavorite ? DesignTokens.Colors.vintageBurgundy : DesignTokens.Colors.inkPrimaryUI)
                        .frame(width: 38, height: 38)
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

                Button {
                    showingSettingsSheet = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                        .frame(width: 38, height: 38)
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

                Button {
                    viewModel.textController.dismissKeyboard()
                    viewModel.prepareExports()
                    showingExportSheet = true
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(DesignTokens.Colors.paperIvory)
                        .frame(width: 38, height: 38)
                        .background(
                            Circle()
                                .fill(DesignTokens.Colors.warmBrown)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("editor.action.export"))
            }
        }
    }

    // MARK: - Slim Journal Metadata Ribbon

    private var journalMetadataRibbon: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: DesignTokens.Spacing.xs) {
                // Mood Pill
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

                // Weather Menu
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

                // Date Pill
                Button {
                    showingDatePickerSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "calendar")
                            .font(.system(size: 11))
                        Text(formattedShortDate)
                            .font(DesignTokens.Typography.monoCaption)
                    }
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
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

                // Tags Pill
                Button {
                    showingTagsSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "tag")
                            .font(.system(size: 11))
                        if viewModel.tags.isEmpty {
                            Text("journal.meta.tags")
                                .font(DesignTokens.Typography.uiCaption)
                        } else {
                            Text("#\(viewModel.tags.count)")
                                .font(DesignTokens.Typography.monoCaption)
                        }
                    }
                    .foregroundStyle(viewModel.tags.isEmpty ? DesignTokens.Colors.secondaryText : DesignTokens.Colors.warmBrown)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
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

                // PhotosUI Picker Pill
                let photoCount = viewModel.attachments.count
                PhotosPicker(selection: $selectedPhotoItem, matching: .images, photoLibrary: .shared()) {
                    HStack(spacing: 4) {
                        Image(systemName: "photo")
                            .font(.system(size: 11))
                        if photoCount == 0 {
                            Text("journal.meta.photo")
                                .font(DesignTokens.Typography.uiCaption)
                        } else {
                            Text("\(photoCount)")
                                .font(DesignTokens.Typography.monoCaption)
                        }
                    }
                    .foregroundStyle(photoCount == 0 ? DesignTokens.Colors.secondaryText : DesignTokens.Colors.sageAccent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(DesignTokens.Colors.surfaceElevated)
                            .overlay(
                                Capsule()
                                    .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8)
                            )
                    )
                }
            }
            .padding(.vertical, 2)
        }
        .frame(maxWidth: DesignTokens.Spacing.maxEditorialWidth)
    }

    private func ribbonPill(icon: String, labelKey: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 11))
            Text(LocalizedStringKey(labelKey))
                .font(DesignTokens.Typography.uiCaption)
        }
        .foregroundStyle(DesignTokens.Colors.secondaryText)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(DesignTokens.Colors.surfaceElevated)
                .overlay(
                    Capsule()
                        .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8)
                )
        )
    }

    private var autoSaveBadge: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(statusDotColor)
                .frame(width: 6, height: 6)

            Group {
                switch viewModel.autoSaveState {
                case .saving:
                    Text("editor.status.saving")
                case .failed:
                    Text("editor.status.error")
                case .idle, .saved:
                    Text("editor.status.saved")
                }
            }
            .font(DesignTokens.Typography.monoCaption)
            .foregroundStyle(DesignTokens.Colors.secondaryText)

            if viewModel.realisticModeEnabled {
                Text("•")
                    .foregroundStyle(DesignTokens.Colors.mutedMetaText)
                Image(systemName: "lock.fill")
                    .font(.system(size: 9))
                    .foregroundStyle(DesignTokens.Colors.vintageBurgundy)
            }
        }
    }

    private var statusDotColor: Color {
        switch viewModel.autoSaveState {
        case .saving:
            return DesignTokens.Colors.warmBrown
        case .failed:
            return DesignTokens.Colors.destructiveRust
        case .idle, .saved:
            return DesignTokens.Colors.sageAccent
        }
    }

    // MARK: - Paper Stage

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

                Rectangle()
                    .fill(Color(hex: viewModel.activePaper.ruleColorHex).opacity(0.75))
                    .frame(height: 0.7)
                    .padding(.horizontal, 26)

                // Optional writing prompt whisper banner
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

                // Optional taped Polaroid photo strip
                if !viewModel.attachments.isEmpty {
                    attachedPhotoStrip
                        .padding(.top, 10)
                }

                // Authoritative UITextView + Deterministic Ink Overlay
                ZStack(alignment: .topLeading) {
                    if viewModel.bodyText.isEmpty {
                        Text("editor.placeholder")
                            .font(.custom(viewModel.activeFont.primaryLatinPostScriptName, size: CGFloat(viewModel.activeFont.defaultPointSize)))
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
