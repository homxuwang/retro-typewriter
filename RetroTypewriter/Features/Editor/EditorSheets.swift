import SwiftUI
import UniformTypeIdentifiers

// MARK: - Typewriter Settings Sheet (Paper, Ink, Sound, Haptics, Keyboard, Realistic Mode)

struct EditorSettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    let viewModel: TypewriterEditorViewModel
    var environment: AppEnvironment? = nil

    private var unlockedTypewriters: [TypewriterThemeManifest] {
        guard let entitlement = environment?.entitlementService else {
            return viewModel.availableTypewriters.filter { $0.isFree || $0.id == viewModel.activeTypewriter.id }
        }
        return viewModel.availableTypewriters.filter {
            entitlement.canUseAsset($0) || $0.id == viewModel.activeTypewriter.id
        }
    }

    private var unlockedPapers: [PaperThemeManifest] {
        guard let entitlement = environment?.entitlementService else {
            return viewModel.availablePapers.filter { $0.isFree || $0.id == viewModel.activePaper.id }
        }
        return viewModel.availablePapers.filter {
            entitlement.canUseAsset($0) || $0.id == viewModel.activePaper.id
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                    typewriterSection
                    paperSection
                    inkSection
                    fontSection
                    if let ambient = environment?.ambientSoundEngine {
                        ambientSection(ambient)
                    }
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

    private func ambientSection(_ ambient: AmbientSoundEngine) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            Text("ambient.section.title")
                .font(DesignTokens.Typography.editorialSubhead)
                .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

            HStack(spacing: 8) {
                ForEach(AmbientSoundscape.allCases) { scape in
                    let selected = ambient.activeSoundscape == scape
                    Button {
                        ambient.select(scape)
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: scape.systemImage)
                                .font(.system(size: 13))
                            Text(LocalizedStringKey(scape.localizationKey))
                                .font(DesignTokens.Typography.monoCaption)
                                .lineLimit(1)
                        }
                        .foregroundStyle(selected ? DesignTokens.Colors.paperIvory : DesignTokens.Colors.inkPrimaryUI)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(selected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.surfaceElevated)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: selected ? 0 : 0.8)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var typewriterSection: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            Text("settings.section.typewriter")
                .font(DesignTokens.Typography.editorialSubhead)
                .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: DesignTokens.Spacing.sm) {
                    ForEach(unlockedTypewriters) { tw in
                        let isSelected = tw.id == viewModel.activeTypewriter.id
                        Button {
                            viewModel.selectTypewriter(tw)
                        } label: {
                            VStack(spacing: 6) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: DesignTokens.Radii.paper, style: .continuous)
                                        .fill(
                                            LinearGradient(
                                                colors: [Color(hex: tw.chassisHighlightHex), Color(hex: tw.chassisPrimaryHex)],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                        )
                                        .frame(width: 108, height: 54)
                                        .overlay(alignment: .top) {
                                            Capsule()
                                                .fill(Color(hex: tw.metalTrimHex).opacity(0.75))
                                                .frame(height: 3)
                                                .padding(.horizontal, 12)
                                                .padding(.top, 8)
                                        }
                                        .overlay(alignment: .bottom) {
                                            HStack(spacing: 4) {
                                                ForEach(0..<4, id: \.self) { _ in
                                                    RoundedRectangle(cornerRadius: tw.keycapStyle == .vintageRoundRing ? 6 : 3)
                                                        .fill(Color(hex: tw.keycapFillHex))
                                                        .overlay(
                                                            RoundedRectangle(cornerRadius: tw.keycapStyle == .vintageRoundRing ? 6 : 3)
                                                                .stroke(Color(hex: tw.keycapRingHex), lineWidth: 0.9)
                                                        )
                                                        .frame(width: 11, height: 11)
                                                }
                                            }
                                            .padding(.bottom, 8)
                                        }
                                }
                                .overlay(
                                    RoundedRectangle(cornerRadius: DesignTokens.Radii.paper, style: .continuous)
                                        .stroke(
                                            isSelected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.hairlineDivider,
                                            lineWidth: isSelected ? 2 : 0.8
                                        )
                                )

                                Text(LocalizedStringKey(tw.localizedNameKey))
                                    .font(DesignTokens.Typography.uiCaption)
                                    .foregroundStyle(isSelected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.secondaryText)
                                    .lineLimit(1)
                            }
                            .frame(width: 110)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private var paperSection: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            Text("settings.section.paper")
                .font(DesignTokens.Typography.editorialSubhead)
                .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: DesignTokens.Spacing.sm) {
                    ForEach(unlockedPapers) { paper in
                        let isSelected = paper.id == viewModel.activePaper.id
                        Button {
                            viewModel.selectPaper(paper)
                        } label: {
                            VStack(spacing: DesignTokens.Spacing.xs) {
                                PaperSurfaceView(paper: paper, lineHeight: 14, topInset: 10, leftMarginX: 12)
                                    .frame(width: 96, height: 68)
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

    private var fontSection: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            Text("settings.section.font")
                .font(DesignTokens.Typography.editorialSubhead)
                .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

            VStack(spacing: DesignTokens.Spacing.xs) {
                ForEach(viewModel.availableFonts) { scheme in
                    let isSelected = scheme.id == viewModel.activeFont.id
                    Button {
                        viewModel.selectFont(scheme)
                    } label: {
                        HStack(spacing: DesignTokens.Spacing.sm) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(LocalizedStringKey(scheme.localizedNameKey))
                                    .font(DesignTokens.Typography.uiCallout.weight(.medium))
                                    .foregroundStyle(isSelected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.inkPrimaryUI)
                                Text("Aa 1968 · 慢写一页好时光")
                                    .font(FontSchemeResolver.swiftUIFont(for: scheme, scale: 0.84))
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
                                            lineWidth: isSelected ? 1.5 : 0.8
                                        )
                                )
                        )
                    }
                    .buttonStyle(.plain)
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

// MARK: - Journal Tags & Date Sheets

struct JournalTagsEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    let tags: [String]
    let onAddTag: (String) -> Void
    let onRemoveTag: (String) -> Void

    @State private var draftTag: String = ""

    private let suggestedTags = ["SlowLiving", "Coffee", "Gratitude", "Travel", "Reading", "RainyDay"]

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                HStack(spacing: DesignTokens.Spacing.xs) {
                    TextField(String(localized: "journal.tags.placeholder"), text: $draftTag)
                        .textFieldStyle(.plain)
                        .font(DesignTokens.Typography.uiBody)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: DesignTokens.Radii.card)
                                .fill(DesignTokens.Colors.surfaceElevated)
                                .overlay(
                                    RoundedRectangle(cornerRadius: DesignTokens.Radii.card)
                                        .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8)
                                )
                        )
                        .onSubmit {
                            commitTag()
                        }

                    Button {
                        commitTag()
                    } label: {
                        Text("journal.tags.add")
                            .font(DesignTokens.Typography.uiCallout.weight(.medium))
                            .foregroundStyle(DesignTokens.Colors.paperIvory)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: DesignTokens.Radii.button)
                                    .fill(DesignTokens.Colors.warmBrown)
                            )
                    }
                    .buttonStyle(.plain)
                }

                if !tags.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: DesignTokens.Spacing.xs) {
                            ForEach(tags, id: \.self) { tag in
                                HStack(spacing: 4) {
                                    Text("#\(tag)")
                                        .font(DesignTokens.Typography.monoCaption)
                                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                                    Button {
                                        onRemoveTag(tag)
                                    } label: {
                                        Image(systemName: "xmark")
                                            .font(.system(size: 10, weight: .semibold))
                                            .foregroundStyle(DesignTokens.Colors.secondaryText)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule()
                                        .fill(DesignTokens.Colors.sageAccent.opacity(0.22))
                                )
                            }
                        }
                    }
                }

                Text("journal.tags.suggestions")
                    .font(DesignTokens.Typography.uiCaption)
                    .foregroundStyle(DesignTokens.Colors.secondaryText)
                    .padding(.top, 4)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 95), spacing: 8)], spacing: 8) {
                    ForEach(suggestedTags, id: \.self) { suggestion in
                        Button {
                            onAddTag(suggestion)
                        } label: {
                            Text("#\(suggestion)")
                                .font(DesignTokens.Typography.monoCaption)
                                .foregroundStyle(DesignTokens.Colors.warmBrown)
                                .frame(maxWidth: .infinity)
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
                    }
                }

                Spacer()
            }
            .padding(DesignTokens.Spacing.md)
            .background(DesignTokens.Colors.deskBackground)
            .navigationTitle(Text("journal.meta.tags"))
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

    private func commitTag() {
        guard !draftTag.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        onAddTag(draftTag)
        draftTag = ""
    }
}

struct JournalDatePickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State var date: Date
    let onChangeDate: (Date) -> Void

    var body: some View {
        NavigationStack {
            VStack {
                DatePicker(
                    "",
                    selection: $date,
                    displayedComponents: [.date]
                )
                .datePickerStyle(.graphical)
                .tint(DesignTokens.Colors.warmBrown)
                .padding(DesignTokens.Spacing.md)
                .onChange(of: date) { _, newValue in
                    onChangeDate(newValue)
                }

                Spacer()
            }
            .background(DesignTokens.Colors.deskBackground)
            .navigationTitle(Text("journal.meta.date"))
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

// MARK: - Offscreen Export Preview Sheet (PNG & Multi-page A4 PDF)

struct ExportablePNGTransfer: Transferable {
    let pngData: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { item in
            item.pngData
        }
        .suggestedFileName("RetroTypewriter.png")
    }
}

struct ExportablePDFTransfer: Transferable {
    let pdfData: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .pdf) { item in
            item.pdfData
        }
        .suggestedFileName("RetroTypewriter.pdf")
    }
}

private enum Phase2ExportFormat: String, CaseIterable {
    case png
    case a4PDF
}

struct ExportPreviewSheet: View {
    @Environment(\.dismiss) private var dismiss
    let viewModel: TypewriterEditorViewModel
    @State private var selectedFormat: Phase2ExportFormat = .png

    var body: some View {
        NavigationStack {
            VStack(spacing: DesignTokens.Spacing.md) {
                Picker("", selection: $selectedFormat) {
                    Text("export.format.png").tag(Phase2ExportFormat.png)
                    Text("export.format.pdf").tag(Phase2ExportFormat.a4PDF)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, DesignTokens.Spacing.md)
                .padding(.top, DesignTokens.Spacing.xs)

                if viewModel.isExporting {
                    Spacer()
                    ProgressView()
                        .tint(DesignTokens.Colors.warmBrown)
                    Spacer()
                } else if let output = viewModel.exportedOutput {
                    ScrollView {
                        VStack(spacing: DesignTokens.Spacing.sm) {
                            Image(uiImage: output.image)
                                .resizable()
                                .scaledToFit()
                                .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radii.paper))
                                .analogPaperShadow(lifted: true)
                                .padding(.horizontal, DesignTokens.Spacing.lg)
                                .padding(.top, DesignTokens.Spacing.xs)

                            if selectedFormat == .a4PDF, let pdf = viewModel.exportedPDFOutput {
                                Text("\(pdf.pageCount) A4 PDF")
                                    .font(DesignTokens.Typography.monoCaption)
                                    .foregroundStyle(DesignTokens.Colors.secondaryText)
                            }
                        }
                    }

                    if let feedback = viewModel.photoSaveFeedbackMessage {
                        Text(feedback)
                            .font(DesignTokens.Typography.uiCaption)
                            .foregroundStyle(DesignTokens.Colors.warmBrown)
                    }

                    actionBar(pngOutput: output, pdfOutput: viewModel.exportedPDFOutput)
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

    @ViewBuilder
    private func actionBar(pngOutput: RenderedPNGOutput, pdfOutput: RenderedPDFOutput?) -> some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            if selectedFormat == .png {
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

                ShareLink(
                    item: ExportablePNGTransfer(pngData: pngOutput.pngData),
                    preview: SharePreview(
                        viewModel.titleText.isEmpty ? "Retro Typewriter" : viewModel.titleText,
                        image: Image(uiImage: pngOutput.image)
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
            } else if let pdfOutput {
                ShareLink(
                    item: ExportablePDFTransfer(pdfData: pdfOutput.pdfData),
                    preview: SharePreview(
                        viewModel.titleText.isEmpty ? "Retro Typewriter PDF" : viewModel.titleText
                    )
                ) {
                    Label(String(localized: "export.action.share_pdf"), systemImage: "doc.richtext")
                        .font(DesignTokens.Typography.uiCallout.weight(.medium))
                        .foregroundStyle(DesignTokens.Colors.paperIvory)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(
                            RoundedRectangle(cornerRadius: DesignTokens.Radii.button, style: .continuous)
                                .fill(DesignTokens.Colors.warmBrown)
                        )
                }
            }
        }
        .padding(.horizontal, DesignTokens.Spacing.md)
        .padding(.bottom, DesignTokens.Spacing.md)
    }
}
