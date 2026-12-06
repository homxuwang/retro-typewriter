import SwiftUI

/// 2-column gallery of the 8 built-in vintage Letter Templates.
/// Selecting a template creates a Letter pre-configured with its paper, ink, envelope, wax seal, and stamp.
struct LetterTemplatePickerView: View {
    @Environment(\.dismiss) private var dismiss

    let onSelectTemplate: (LetterTemplateManifest) -> Void

    private let catalog = ThemeCatalog.shared
    private let columns = [
        GridItem(.flexible(), spacing: DesignTokens.Spacing.sm),
        GridItem(.flexible(), spacing: DesignTokens.Spacing.sm)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: DesignTokens.Spacing.md) {
                    ForEach(catalog.letterTemplates) { template in
                        templateCard(template)
                    }
                }
                .padding(DesignTokens.Spacing.md)
                .frame(maxWidth: DesignTokens.Spacing.maxEditorialWidth)
                .frame(maxWidth: .infinity)
            }
            .background(DesignTokens.Colors.deskBackground.ignoresSafeArea())
            .navigationTitle(Text("letters.templates.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "editor.action.cancel")) {
                        dismiss()
                    }
                    .foregroundStyle(DesignTokens.Colors.warmBrown)
                }
            }
        }
    }

    private func templateCard(_ template: LetterTemplateManifest) -> some View {
        let paper = catalog.paper(id: template.defaultPaperID)
        let envelope = catalog.envelope(id: template.defaultEnvelopeID)
        let seal = catalog.waxSeal(id: template.defaultWaxSealID)
        let ink = catalog.ink(id: template.defaultInkID)

        return Button {
            dismiss()
            onSelectTemplate(template)
        } label: {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                // Miniature real stationery preview
                ZStack(alignment: .bottomTrailing) {
                    PaperSurfaceView(paper: paper, lineHeight: 14, topInset: 14, leftMarginX: 12)
                        .frame(height: 108)
                        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radii.paper))
                        .overlay(
                            VStack(alignment: .leading, spacing: 5) {
                                if !template.defaultSalutationKey.isEmpty {
                                    Text(LocalizedStringKey(template.defaultSalutationKey))
                                        .font(.custom("CourierPrime-Regular", size: 11))
                                        .foregroundStyle(Color(hex: ink.hexColor))
                                        .lineLimit(1)
                                }
                                RoundedRectangle(cornerRadius: 1)
                                    .fill(Color(hex: ink.hexColor).opacity(0.24))
                                    .frame(width: 82, height: 2)
                                RoundedRectangle(cornerRadius: 1)
                                    .fill(Color(hex: ink.hexColor).opacity(0.18))
                                    .frame(width: 64, height: 2)
                                Spacer()
                            }
                            .padding(14),
                            alignment: .topLeading
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: DesignTokens.Radii.paper)
                                .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.7)
                        )

                    // Envelope + Wax Seal color emblem badge
                    HStack(spacing: -6) {
                        Circle()
                            .fill(Color(hex: envelope.bodyHex))
                            .frame(width: 22, height: 22)
                            .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                        VintageWaxSealView(seal: seal, size: 22)
                    }
                    .padding(8)
                }

                Text(LocalizedStringKey(template.localizedNameKey))
                    .font(DesignTokens.Typography.editorialSubhead)
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                    .lineLimit(1)

                Text(LocalizedStringKey(template.subtitleKey))
                    .font(DesignTokens.Typography.uiCaption)
                    .foregroundStyle(DesignTokens.Colors.secondaryText)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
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
}
