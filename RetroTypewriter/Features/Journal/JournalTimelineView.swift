import SwiftUI

/// Chronological editorial paper-card timeline for Journal entries.
struct JournalTimelineView: View {
    let viewModel: JournalViewModel
    let onSelectDocument: (Document) -> Void
    let onCreateNew: () -> Void

    var body: some View {
        let sections = viewModel.timelineSections
        if sections.isEmpty {
            emptyState
        } else {
            LazyVStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                ForEach(sections) { section in
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                        Text(section.title)
                            .font(DesignTokens.Typography.editorialSubhead)
                            .foregroundStyle(DesignTokens.Colors.secondaryText)
                            .padding(.top, 4)

                        ForEach(section.entries, id: \.id) { entry in
                            JournalEntryCardView(
                                document: entry,
                                fileStorage: viewModel.fileStorage,
                                onTap: { onSelectDocument(entry) }
                            )
                        }
                    }
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: DesignTokens.Spacing.sm) {
            Image(systemName: viewModel.hasActiveFilters ? "magnifyingglass" : "book.closed")
                .font(.system(size: 30, weight: .light))
                .foregroundStyle(DesignTokens.Colors.warmBrown.opacity(0.75))

            Text(LocalizedStringKey(viewModel.hasActiveFilters ? "journal.empty.filtered.title" : "journal.empty.title"))
                .font(DesignTokens.Typography.editorialSubhead)
                .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

            Text(LocalizedStringKey(viewModel.hasActiveFilters ? "journal.empty.filtered.subtitle" : "journal.empty.subtitle"))
                .font(DesignTokens.Typography.uiCaption)
                .foregroundStyle(DesignTokens.Colors.secondaryText)
                .multilineTextAlignment(.center)

            if viewModel.hasActiveFilters {
                Button {
                    viewModel.clearFilters()
                } label: {
                    Text("journal.filter.clear")
                        .font(DesignTokens.Typography.uiCallout.weight(.medium))
                        .foregroundStyle(DesignTokens.Colors.warmBrown)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(
                            Capsule()
                                .stroke(DesignTokens.Colors.warmBrown, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            } else {
                Button(action: onCreateNew) {
                    Text("home.entry.journal")
                        .font(DesignTokens.Typography.uiCallout.weight(.medium))
                        .foregroundStyle(DesignTokens.Colors.paperIvory)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(DesignTokens.Colors.warmBrown))
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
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
}

/// Shared paper-textured journal summary card used in both Timeline and Calendar day list.
struct JournalEntryCardView: View {
    let document: Document
    let fileStorage: FileStorageService
    let onTap: () -> Void

    var body: some View {
        let paper = ThemeCatalog.shared.paper(id: document.paperID)
        let attachments = (document.attachments ?? []).sorted(by: { $0.sortOrder < $1.sortOrder })
        let tags = document.journalMetadata?.tags ?? []

        Button(action: onTap) {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                // Top metadata bar: date, mood, weather, favorite
                HStack(spacing: 8) {
                    Text(formattedDate)
                        .font(DesignTokens.Typography.monoCaption)
                        .tracking(0.8)
                        .foregroundStyle(DesignTokens.Colors.secondaryText)

                    if let mood = document.journalMetadata?.mood {
                        MoodArtworkView(mood: mood, size: 18)
                    }

                    if let weather = document.journalMetadata?.weather {
                        WeatherArtworkView(weather: weather, size: 15, tint: DesignTokens.Colors.warmBrown)
                    }

                    Spacer()

                    if document.isFavorite {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(DesignTokens.Colors.vintageBurgundy)
                    }
                }

                // Title
                if !document.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(document.title)
                        .font(DesignTokens.Typography.editorialSubhead)
                        .foregroundStyle(DesignTokens.Colors.inkBlack)
                        .lineLimit(1)
                }

                // Excerpt + up to 2 Polaroid photo thumbnails
                HStack(alignment: .top, spacing: DesignTokens.Spacing.sm) {
                    Text(document.bodyText.isEmpty ? String(localized: "editor.placeholder") : document.bodyText)
                        .font(.custom("CourierPrime-Regular", size: 13.5))
                        .foregroundStyle(DesignTokens.Colors.inkBlack.opacity(0.82))
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if !attachments.isEmpty {
                        HStack(spacing: 6) {
                            ForEach(attachments.prefix(2), id: \.id) { att in
                                if let image = fileStorage.loadThumbnail(relativePath: att.localFilePath) {
                                    Image(uiImage: image)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 52, height: 52)
                                        .clipped()
                                        .padding(3)
                                        .background(Color.white)
                                        .clipShape(RoundedRectangle(cornerRadius: 2))
                                        .shadow(color: DesignTokens.Colors.shadowTint.opacity(0.14), radius: 3, y: 1.5)
                                }
                            }
                        }
                    }
                }

                // Optional tags strip
                if !tags.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(tags.prefix(4), id: \.self) { tag in
                            Text("#\(tag)")
                                .font(DesignTokens.Typography.monoCaption)
                                .foregroundStyle(DesignTokens.Colors.warmBrown)
                        }
                    }
                    .padding(.top, 2)
                }
            }
            .padding(DesignTokens.Spacing.md)
            .background(
                PaperSurfaceView(paper: paper, lineHeight: 18, topInset: 20, leftMarginX: 16)
                    .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radii.paper))
            )
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokens.Radii.paper)
                    .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.7)
            )
            .analogPaperShadow()
        }
        .buttonStyle(.plain)
    }

    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM dd, yyyy · HH:mm"
        return formatter.string(from: document.documentDate).uppercased()
    }
}
