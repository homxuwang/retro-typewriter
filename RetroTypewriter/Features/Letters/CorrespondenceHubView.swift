import SwiftUI

private enum CorrespondenceSegment: String, CaseIterable {
    case letters
    case postcards
}

private enum CorrespondenceStatusFilter: String, CaseIterable {
    case all
    case drafts
    case completed
    case favorites

    var localizationKey: String {
        "correspondence.filter.\(rawValue)"
    }
}

/// Complete Letters & Postcards Collection screen (Section 7 & 14).
/// Displays vintage envelope/stationery cards for Letters and 2-column photo postcards for Postcards.
struct CorrespondenceHubView: View {
    let environment: AppEnvironment
    let router: AppRouter

    @State private var segment: CorrespondenceSegment = .letters
    @State private var statusFilter: CorrespondenceStatusFilter = .all
    @State private var letters: [Document] = []
    @State private var postcards: [Document] = []
    @State private var showingLetterTemplatePicker = false
    @State private var selectedLetterForPreview: Document?
    @State private var selectedPostcardForPreview: Document?

    private let catalog = ThemeCatalog.shared
    private let postcardColumns = [
        GridItem(.flexible(), spacing: DesignTokens.Spacing.sm),
        GridItem(.flexible(), spacing: DesignTokens.Spacing.sm)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                    headerRow
                    segmentBar
                    statusFilterBar

                    if segment == .letters {
                        lettersSection
                    } else {
                        postcardsSection
                    }
                }
                .padding(.horizontal, DesignTokens.Spacing.md)
                .padding(.top, DesignTokens.Spacing.sm)
                .padding(.bottom, DesignTokens.Spacing.xl)
                .frame(maxWidth: DesignTokens.Spacing.maxEditorialWidth)
                .frame(maxWidth: .infinity)
            }
            .background(DesignTokens.Colors.deskBackground.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(item: $selectedLetterForPreview) { doc in
                LetterPreviewView(document: doc, environment: environment, router: router)
            }
            .navigationDestination(item: $selectedPostcardForPreview) { doc in
                PostcardPreviewView(document: doc, environment: environment, router: router)
            }
            .sheet(isPresented: $showingLetterTemplatePicker) {
                LetterTemplatePickerView { template in
                    createLetter(from: template)
                }
            }
            .onAppear(perform: reload)
            .onChange(of: router.dataRevision) { _, _ in
                reload()
            }
        }
    }

    private var headerRow: some View {
        HStack {
            Text("tab.letters")
                .font(DesignTokens.Typography.editorialDisplay)
                .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

            Spacer()

            Button {
                if segment == .letters {
                    showingLetterTemplatePicker = true
                } else {
                    createPostcard()
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "plus")
                        .font(.system(size: 13, weight: .semibold))
                    Text(LocalizedStringKey(segment == .letters ? "home.entry.letter" : "home.entry.postcard"))
                        .font(DesignTokens.Typography.uiCaption.weight(.medium))
                }
                .foregroundStyle(DesignTokens.Colors.paperIvory)
                .padding(.horizontal, 14)
                .frame(height: 38)
                .background(Capsule().fill(DesignTokens.Colors.warmBrown))
            }
            .buttonStyle(.plain)
        }
    }

    private var segmentBar: some View {
        Picker("", selection: $segment) {
            Text("correspondence.segment.letters").tag(CorrespondenceSegment.letters)
            Text("correspondence.segment.postcards").tag(CorrespondenceSegment.postcards)
        }
        .pickerStyle(.segmented)
    }

    private var statusFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: DesignTokens.Spacing.xs) {
                ForEach(CorrespondenceStatusFilter.allCases, id: \.self) { filter in
                    let selected = statusFilter == filter
                    Button {
                        statusFilter = filter
                    } label: {
                        Text(LocalizedStringKey(filter.localizationKey))
                            .font(DesignTokens.Typography.uiCaption.weight(selected ? .semibold : .regular))
                            .foregroundStyle(selected ? DesignTokens.Colors.paperIvory : DesignTokens.Colors.inkPrimaryUI)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 7)
                            .background(
                                Capsule()
                                    .fill(selected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.surfaceElevated)
                                    .overlay(
                                        Capsule()
                                            .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: selected ? 0 : 0.8)
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Letters List

    @ViewBuilder
    private var lettersSection: some View {
        let items = applyFilter(to: letters)
        if items.isEmpty {
            emptyCorrespondenceCard(
                icon: "envelope.open",
                titleKey: "letters.empty.title",
                subtitleKey: "letters.empty.subtitle",
                actionKey: "home.entry.letter"
            ) {
                showingLetterTemplatePicker = true
            }
        } else {
            LazyVStack(spacing: DesignTokens.Spacing.md) {
                ForEach(items, id: \.id) { doc in
                    Button {
                        selectedLetterForPreview = doc
                    } label: {
                        letterCollectionCard(doc)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func letterCollectionCard(_ doc: Document) -> some View {
        let meta = doc.letterMetadata
        let envelope = catalog.envelope(id: meta?.envelopeID ?? "env_kraft_classic")
        let seal = catalog.waxSeal(id: meta?.waxSealID ?? "seal_burgundy_rose")
        let stamp = meta?.stampID.map { catalog.stamp(id: $0) }
        let isSealed = (meta?.sealedAt != nil) || doc.status == .completed

        return HStack(spacing: DesignTokens.Spacing.md) {
            VintageEnvelopeView(
                envelope: envelope,
                waxSeal: seal,
                stamp: stamp,
                recipient: "",
                isSealed: isSealed,
                showLetterPeeking: !isSealed
            )
            .frame(width: 112)

            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(isSealed ? String(localized: "correspondence.badge.sealed") : String(localized: "correspondence.badge.draft"))
                        .font(DesignTokens.Typography.monoCaption)
                        .foregroundStyle(isSealed ? DesignTokens.Colors.vintageBurgundy : DesignTokens.Colors.sageAccent)
                    Spacer()
                    if doc.isFavorite {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(DesignTokens.Colors.vintageBurgundy)
                    }
                }

                Text(letterDisplayTitle(doc))
                    .font(DesignTokens.Typography.editorialSubhead)
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                    .lineLimit(1)

                Text(doc.bodyText.isEmpty ? String(localized: "editor.placeholder") : doc.bodyText)
                    .font(.custom("CourierPrime-Regular", size: 12.5))
                    .foregroundStyle(DesignTokens.Colors.secondaryText)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                Text(doc.documentDate.formatted(date: .abbreviated, time: .omitted))
                    .font(DesignTokens.Typography.monoCaption)
                    .foregroundStyle(DesignTokens.Colors.mutedMetaText)
            }
            Spacer(minLength: 0)
        }
        .padding(DesignTokens.Spacing.md)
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

    // MARK: - Postcards Grid

    @ViewBuilder
    private var postcardsSection: some View {
        let items = applyFilter(to: postcards)
        if items.isEmpty {
            emptyCorrespondenceCard(
                icon: "photo.on.rectangle.angled",
                titleKey: "postcards.empty.title",
                subtitleKey: "postcards.empty.subtitle",
                actionKey: "home.entry.postcard"
            ) {
                createPostcard()
            }
        } else {
            LazyVGrid(columns: postcardColumns, spacing: DesignTokens.Spacing.md) {
                ForEach(items, id: \.id) { doc in
                    Button {
                        selectedPostcardForPreview = doc
                    } label: {
                        postcardCollectionCard(doc)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func postcardCollectionCard(_ doc: Document) -> some View {
        let meta = doc.postcardMetadata
        let template = catalog.postcardTemplate(id: meta?.layoutID ?? "pc_classic")
        let thumb: UIImage? = {
            if let fid = meta?.frontImageID,
               let att = doc.attachments?.first(where: { $0.id == fid }) {
                return environment.fileStorage.loadThumbnail(relativePath: att.localFilePath)
            }
            if let first = doc.attachments?.first {
                return environment.fileStorage.loadThumbnail(relativePath: first.localFilePath)
            }
            return nil
        }()

        let snapshot = PostcardExportSnapshot(
            title: doc.title,
            bodyText: doc.bodyText,
            documentDate: doc.documentDate,
            renderSeed: doc.unsignedRenderSeed,
            locationText: meta?.locationText ?? "",
            recipient: meta?.recipient ?? "",
            addressText: meta?.addressText ?? "",
            frontImage: thumb,
            filterID: meta?.filterID ?? template.defaultFilterID,
            template: template,
            paper: catalog.paper(id: doc.paperID),
            ink: catalog.ink(id: doc.inkID),
            fontScheme: catalog.fontScheme(id: doc.fontID),
            stamp: catalog.stamp(id: meta?.stampID ?? "stamp_botanical_fern"),
            postmark: catalog.postmark(id: meta?.postmarkID ?? "postmark_circle_waves")
        )

        return VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .topTrailing) {
                PostcardFrontLiveView(snapshot: snapshot)

                Image(systemName: "arrow.triangle.2.circlepath.circle.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(DesignTokens.Colors.paperIvory.opacity(0.9))
                    .padding(6)
            }

            HStack {
                Text(doc.title.isEmpty ? String(localized: "postcard.untitled") : doc.title)
                    .font(DesignTokens.Typography.editorialSubhead)
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                    .lineLimit(1)
                Spacer()
                if doc.isFavorite {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(DesignTokens.Colors.vintageBurgundy)
                }
            }

            if let loc = meta?.locationText, !loc.isEmpty {
                Text(loc)
                    .font(DesignTokens.Typography.monoCaption)
                    .foregroundStyle(DesignTokens.Colors.secondaryText)
                    .lineLimit(1)
            }
        }
    }

    private func emptyCorrespondenceCard(
        icon: String,
        titleKey: String,
        subtitleKey: String,
        actionKey: String,
        action: @escaping () -> Void
    ) -> some View {
        VStack(spacing: DesignTokens.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 32, weight: .light))
                .foregroundStyle(DesignTokens.Colors.warmBrown.opacity(0.75))
            Text(LocalizedStringKey(titleKey))
                .font(DesignTokens.Typography.editorialSubhead)
                .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
            Text(LocalizedStringKey(subtitleKey))
                .font(DesignTokens.Typography.uiCaption)
                .foregroundStyle(DesignTokens.Colors.secondaryText)
                .multilineTextAlignment(.center)

            Button(action: action) {
                Text(LocalizedStringKey(actionKey))
                    .font(DesignTokens.Typography.uiCallout.weight(.medium))
                    .foregroundStyle(DesignTokens.Colors.paperIvory)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(DesignTokens.Colors.warmBrown))
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DesignTokens.Spacing.xl)
        .padding(.horizontal, DesignTokens.Spacing.lg)
        .background(
            RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                .fill(DesignTokens.Colors.surfaceElevated)
                .overlay(
                    RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                        .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8)
                )
        )
    }

    // MARK: - Helpers & Actions

    private func applyFilter(to docs: [Document]) -> [Document] {
        switch statusFilter {
        case .all:
            return docs
        case .drafts:
            return docs.filter { $0.status == .draft }
        case .completed:
            return docs.filter { $0.status == .completed }
        case .favorites:
            return docs.filter(\.isFavorite)
        }
    }

    private func letterDisplayTitle(_ doc: Document) -> String {
        let title = doc.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !title.isEmpty { return title }
        if let recipient = doc.letterMetadata?.recipient.trimmingCharacters(in: .whitespacesAndNewlines),
           !recipient.isEmpty {
            return recipient
        }
        return String(localized: "editor.title.placeholder")
    }

    private func createLetter(from template: LetterTemplateManifest) {
        guard let settings = try? environment.documentRepository.fetchOrCreateSettings(),
              let doc = try? environment.documentRepository.createDocument(
                type: .letter,
                paperID: template.defaultPaperID,
                inkID: template.defaultInkID,
                typewriterID: settings.selectedTypewriterID,
                fontID: settings.defaultFontID
              ) else {
            return
        }
        if doc.letterMetadata == nil {
            doc.letterMetadata = LetterMetadata(documentID: doc.id, document: doc)
        }
        doc.letterMetadata?.templateID = template.id
        doc.letterMetadata?.envelopeID = template.defaultEnvelopeID
        doc.letterMetadata?.waxSealID = template.defaultWaxSealID
        doc.letterMetadata?.stampID = template.defaultStampID
        if !template.defaultSalutationKey.isEmpty {
            doc.letterMetadata?.recipient = String(localized: String.LocalizationValue(template.defaultSalutationKey))
        }
        if !template.defaultSignatureKey.isEmpty {
            doc.letterMetadata?.signature = String(localized: String.LocalizationValue(template.defaultSignatureKey))
        }
        try? environment.documentRepository.save()
        router.presentEditor(for: doc)
    }

    private func createPostcard() {
        guard let settings = try? environment.documentRepository.fetchOrCreateSettings(),
              let doc = try? environment.documentRepository.createDocument(
                type: .postcard,
                paperID: "paper_ivory_plain",
                inkID: settings.defaultInkID,
                typewriterID: settings.selectedTypewriterID,
                fontID: settings.defaultFontID
              ) else {
            return
        }
        router.presentEditor(for: doc)
    }

    private func reload() {
        letters = (try? environment.documentRepository.fetchDocuments(ofType: .letter)) ?? []
        postcards = (try? environment.documentRepository.fetchDocuments(ofType: .postcard)) ?? []
    }
}
