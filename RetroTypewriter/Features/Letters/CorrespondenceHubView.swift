import SwiftUI

/// Phase 2 entry hub for Letters & Postcards allowing immediate draft creation
/// with the unified typewriter engine ahead of Phase 3 envelope/wax-seal & dual-side flows.
struct CorrespondenceHubView: View {
    let environment: AppEnvironment
    let router: AppRouter

    @State private var letterDrafts: [Document] = []
    @State private var postcardDrafts: [Document] = []

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                    Text("tab.letters")
                        .font(DesignTokens.Typography.editorialDisplay)
                        .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

                    HStack(spacing: DesignTokens.Spacing.sm) {
                        actionCard(
                            titleKey: "home.entry.letter",
                            subtitleKey: "letters.hub.letter_desc",
                            icon: "envelope.open",
                            tint: DesignTokens.Colors.dustyRose
                        ) {
                            createAndOpen(type: .letter)
                        }

                        actionCard(
                            titleKey: "home.entry.postcard",
                            subtitleKey: "letters.hub.postcard_desc",
                            icon: "photo.on.rectangle.angled",
                            tint: DesignTokens.Colors.sageAccent
                        ) {
                            createAndOpen(type: .postcard)
                        }
                    }

                    let combined = (letterDrafts + postcardDrafts).sorted(by: { $0.updatedAt > $1.updatedAt })
                    if !combined.isEmpty {
                        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                            Text("letters.hub.drafts")
                                .font(DesignTokens.Typography.editorialSubhead)
                                .foregroundStyle(DesignTokens.Colors.secondaryText)

                            ForEach(combined, id: \.id) { doc in
                                JournalEntryCardView(
                                    document: doc,
                                    fileStorage: environment.fileStorage,
                                    onTap: { router.presentEditor(for: doc) }
                                )
                            }
                        }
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
            .onAppear(perform: reload)
            .onChange(of: router.dataRevision) { _, _ in
                reload()
            }
        }
    }

    private func actionCard(
        titleKey: String,
        subtitleKey: String,
        icon: String,
        tint: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .light))
                    .foregroundStyle(tint)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(tint.opacity(0.16)))

                Text(LocalizedStringKey(titleKey))
                    .font(DesignTokens.Typography.editorialSubhead)
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

                Text(LocalizedStringKey(subtitleKey))
                    .font(DesignTokens.Typography.uiCaption)
                    .foregroundStyle(DesignTokens.Colors.secondaryText)
                    .multilineTextAlignment(.leading)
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
            .analogPaperShadow()
        }
        .buttonStyle(.plain)
    }

    private func createAndOpen(type: DocumentType) {
        guard let settings = try? environment.documentRepository.fetchOrCreateSettings(),
              let doc = try? environment.documentRepository.createDocument(
                type: type,
                paperID: settings.defaultPaperID,
                inkID: settings.defaultInkID,
                typewriterID: settings.selectedTypewriterID,
                fontID: settings.defaultFontID
              ) else {
            return
        }
        router.presentEditor(for: doc)
    }

    private func reload() {
        letterDrafts = (try? environment.documentRepository.fetchDocuments(ofType: .letter)) ?? []
        postcardDrafts = (try? environment.documentRepository.fetchDocuments(ofType: .postcard)) ?? []
    }
}
