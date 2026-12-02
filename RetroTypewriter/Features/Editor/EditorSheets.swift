import SwiftUI
import UniformTypeIdentifiers

// MARK: - Typewriter Settings Sheet (Paper, Ink, Sound, Haptics, Keyboard, Realistic Mode)

struct EditorSettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    let viewModel: TypewriterEditorViewModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                    paperSection
                    inkSection
                    experienceSection
                }
                .padding(DesignTokens.Spacing.md)
            }
            .background(DesignTokens.Colors.deskBackground)
            .navigationTitle(Text("editor.action.customize"))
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

    private var paperSection: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            Text("settings.section.paper")
                .font(DesignTokens.Typography.editorialSubhead)
                .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

            HStack(spacing: DesignTokens.Spacing.sm) {
                ForEach(viewModel.availablePapers) { paper in
                    let isSelected = paper.id == viewModel.activePaper.id
                    Button {
                        viewModel.selectPaper(paper)
                    } label: {
                        VStack(spacing: DesignTokens.Spacing.xs) {
                            PaperSurfaceView(paper: paper, lineHeight: 14, topInset: 10, leftMarginX: 12)
                                .frame(height: 68)
                                .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radii.paper))
                                .overlay(
                                    RoundedRectangle(cornerRadius: DesignTokens.Radii.paper)
                                        .stroke(
                                            isSelected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.hairlineDivider,
                                            lineWidth: isSelected ? 2 : 0.8
                                        )
                                )
                                .analogPaperShadow()

                            Text(LocalizedStringKey(paper.localizedNameKey))
                                .font(DesignTokens.Typography.uiCaption)
                                .foregroundStyle(isSelected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.secondaryText)
                        }
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }

    private var inkSection: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            Text("settings.section.ink")
                .font(DesignTokens.Typography.editorialSubhead)
                .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: DesignTokens.Spacing.sm) {
                    ForEach(viewModel.availableInks) { ink in
                        let isSelected = ink.id == viewModel.activeInk.id
                        Button {
                            viewModel.selectInk(ink)
                        } label: {
                            VStack(spacing: 6) {
                                Circle()
                                    .fill(Color(hex: ink.hexColor))
                                    .frame(width: 34, height: 34)
                                    .overlay(
                                        Circle()
                                            .stroke(DesignTokens.Colors.paperIvory, lineWidth: isSelected ? 2.5 : 0)
                                    )
                                    .overlay(
                                        Circle()
                                            .stroke(
                                                isSelected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.hairlineDivider,
                                                lineWidth: isSelected ? 2 : 0.8
                                            )
                                            .padding(-3)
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
        }
    }

    private var experienceSection: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            Text("settings.section.experience")
                .font(DesignTokens.Typography.editorialSubhead)
                .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

            VStack(spacing: 0) {
                // Keyboard mode picker
                Picker("", selection: Binding(
                    get: { viewModel.keyboardMode },
                    set: { newMode in
                        if newMode != viewModel.keyboardMode {
                            viewModel.toggleKeyboardMode()
                        }
                    }
                )) {
                    Text("editor.keyboard.system").tag(KeyboardMode.system)
                    Text("editor.keyboard.retro").tag(KeyboardMode.retroMechanical)
                }
                .pickerStyle(.segmented)
                .padding(DesignTokens.Spacing.md)

                Divider().background(DesignTokens.Colors.hairlineDivider)

                Toggle(isOn: Binding(
                    get: { viewModel.soundEnabled },
                    set: { viewModel.setSoundEnabled($0) }
                )) {
                    Text("settings.sound.toggle")
                        .font(DesignTokens.Typography.uiBody)
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                }
                .tint(DesignTokens.Colors.warmBrown)
                .padding(DesignTokens.Spacing.md)

                if viewModel.soundEnabled {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("settings.sound.volume")
                            .font(DesignTokens.Typography.uiCaption)
                            .foregroundStyle(DesignTokens.Colors.secondaryText)
                        Slider(
                            value: Binding(
                                get: { viewModel.soundVolume },
                                set: { viewModel.setSoundVolume($0) }
                            ),
                            in: 0...1
                        )
                        .tint(DesignTokens.Colors.warmBrown)
                    }
                    .padding(.horizontal, DesignTokens.Spacing.md)
                    .padding(.bottom, DesignTokens.Spacing.md)
                }

                Divider().background(DesignTokens.Colors.hairlineDivider)

                Toggle(isOn: Binding(
                    get: { viewModel.hapticsEnabled },
                    set: { viewModel.setHapticsEnabled($0) }
                )) {
                    Text("settings.haptics.toggle")
                        .font(DesignTokens.Typography.uiBody)
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                }
                .tint(DesignTokens.Colors.warmBrown)
                .padding(DesignTokens.Spacing.md)

                Divider().background(DesignTokens.Colors.hairlineDivider)

                VStack(alignment: .leading, spacing: 4) {
                    Toggle(isOn: Binding(
                        get: { viewModel.realisticModeEnabled },
                        set: { viewModel.setRealisticModeEnabled($0) }
                    )) {
                        Text("editor.mode.realistic")
                            .font(DesignTokens.Typography.uiBody)
                            .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                    }
                    .tint(DesignTokens.Colors.vintageBurgundy)

                    Text("editor.mode.realistic.hint")
                        .font(DesignTokens.Typography.uiCaption)
                        .foregroundStyle(DesignTokens.Colors.secondaryText)
                }
                .padding(DesignTokens.Spacing.md)
            }
            .background(DesignTokens.Colors.surfaceElevated)
            .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                    .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8)
            )
        }
    }
}

// MARK: - Saved Local Pages Sheet

struct SavedPagesSheet: View {
    @Environment(\.dismiss) private var dismiss
    let viewModel: TypewriterEditorViewModel
    let reduceMotion: Bool

    @State private var documentPendingDelete: Document?

    var body: some View {
        NavigationStack {
            List {
                ForEach(viewModel.savedDocuments, id: \.id) { document in
                    Button {
                        viewModel.openDocument(document, reduceMotion: reduceMotion)
                        dismiss()
                    } label: {
                        HStack(alignment: .top, spacing: DesignTokens.Spacing.sm) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(displayTitle(for: document))
                                    .font(DesignTokens.Typography.editorialSubhead)
                                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                                    .lineLimit(1)

                                Text(previewExcerpt(for: document))
                                    .font(DesignTokens.Typography.uiCaption)
                                    .foregroundStyle(DesignTokens.Colors.secondaryText)
                                    .lineLimit(2)

                                Text(document.updatedAt.formatted(date: .abbreviated, time: .shortened))
                                    .font(DesignTokens.Typography.monoCaption)
                                    .foregroundStyle(DesignTokens.Colors.mutedMetaText)
                            }

                            Spacer()

                            if document.id == viewModel.currentDocument.id {
                                Circle()
                                    .fill(DesignTokens.Colors.sageAccent)
                                    .frame(width: 8, height: 8)
                                    .padding(.top, 6)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowBackground(DesignTokens.Colors.surfaceElevated)
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            documentPendingDelete = document
                        } label: {
                            Label(String(localized: "editor.action.delete"), systemImage: "trash")
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(DesignTokens.Colors.deskBackground)
            .navigationTitle(Text("drafts.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(String(localized: "editor.action.new_page")) {
                        viewModel.createNewPage(reduceMotion: reduceMotion)
                        dismiss()
                    }
                    .foregroundStyle(DesignTokens.Colors.warmBrown)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "editor.action.done")) {
                        dismiss()
                    }
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                }
            }
            .alert(
                String(localized: "drafts.delete.confirm.title"),
                isPresented: Binding(
                    get: { documentPendingDelete != nil },
                    set: { if !$0 { documentPendingDelete = nil } }
                ),
                presenting: documentPendingDelete
            ) { target in
                Button(String(localized: "editor.action.cancel"), role: .cancel) {}
                Button(String(localized: "editor.action.delete"), role: .destructive) {
                    viewModel.deleteDocument(target, reduceMotion: reduceMotion)
                }
            } message: { _ in
                Text("drafts.delete.confirm.message")
            }
        }
    }

    private func displayTitle(for document: Document) -> String {
        let trimmed = document.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        return String(localized: "editor.title.placeholder")
    }

    private func previewExcerpt(for document: Document) -> String {
        let trimmed = document.bodyText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        return String(localized: "editor.placeholder")
    }
}

// MARK: - Offscreen Export Preview Sheet

struct ExportablePNGTransfer: Transferable {
    let pngData: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { item in
            item.pngData
        }
        .suggestedFileName("RetroTypewriter.png")
    }
}

struct ExportPreviewSheet: View {
    @Environment(\.dismiss) private var dismiss
    let viewModel: TypewriterEditorViewModel

    var body: some View {
        NavigationStack {
            VStack(spacing: DesignTokens.Spacing.md) {
                if viewModel.isExporting {
                    Spacer()
                    ProgressView()
                        .tint(DesignTokens.Colors.warmBrown)
                    Spacer()
                } else if let output = viewModel.exportedOutput {
                    ScrollView {
                        Image(uiImage: output.image)
                            .resizable()
                            .scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radii.paper))
                            .analogPaperShadow(lifted: true)
                            .padding(DesignTokens.Spacing.lg)
                    }

                    if let feedback = viewModel.photoSaveFeedbackMessage {
                        Text(feedback)
                            .font(DesignTokens.Typography.uiCaption)
                            .foregroundStyle(DesignTokens.Colors.warmBrown)
                    }

                    HStack(spacing: DesignTokens.Spacing.sm) {
                        Button {
                            viewModel.saveExportedPNGToPhotos()
                        } label: {
                            Label(String(localized: "export.action.save_photos"), systemImage: "photo.badge.arrow.down")
                                .font(DesignTokens.Typography.uiCallout.weight(.medium))
                                .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                                .frame(maxWidth: .infinity, minHeight: 48)
                                .background(
                                    RoundedRectangle(cornerRadius: DesignTokens.Radii.button, style: .continuous)
                                        .fill(DesignTokens.Colors.surfaceElevated)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: DesignTokens.Radii.button, style: .continuous)
                                                .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 1)
                                        )
                                )
                        }
                        .buttonStyle(.plain)

                        let transferItem = ExportablePNGTransfer(pngData: output.pngData)
                        ShareLink(
                            item: transferItem,
                            preview: SharePreview(
                                viewModel.titleText.isEmpty ? "Retro Typewriter" : viewModel.titleText,
                                image: Image(uiImage: output.image)
                            )
                        ) {
                            Label(String(localized: "export.action.share"), systemImage: "square.and.arrow.up")
                                .font(DesignTokens.Typography.uiCallout.weight(.medium))
                                .foregroundStyle(DesignTokens.Colors.paperIvory)
                                .frame(maxWidth: .infinity, minHeight: 48)
                                .background(
                                    RoundedRectangle(cornerRadius: DesignTokens.Radii.button, style: .continuous)
                                        .fill(DesignTokens.Colors.warmBrown)
                                )
                        }
                    }
                    .padding(.horizontal, DesignTokens.Spacing.md)
                    .padding(.bottom, DesignTokens.Spacing.md)
                } else if let errorMessage = viewModel.exportErrorMessage {
                    Spacer()
                    Text(errorMessage)
                        .font(DesignTokens.Typography.uiBody)
                        .foregroundStyle(DesignTokens.Colors.destructiveRust)
                        .padding()
                    Spacer()
                }
            }
            .background(DesignTokens.Colors.deskBackground)
            .navigationTitle(Text("export.title"))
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
