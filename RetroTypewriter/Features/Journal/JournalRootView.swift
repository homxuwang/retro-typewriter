import SwiftUI

/// Root screen for the Journal tab uniting Calendar, Timeline, full-text Search,
/// and Mood / Tag / Favorites filters.
struct JournalRootView: View {
    @State var viewModel: JournalViewModel
    let environment: AppEnvironment
    let router: AppRouter

    @State private var selectedDocumentForDetail: Document?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                    headerRow
                    searchBar
                    filterPillBar

                    switch viewModel.displayMode {
                    case .calendar:
                        JournalCalendarView(
                            viewModel: viewModel,
                            onSelectDocument: { selectedDocumentForDetail = $0 },
                            onCreateForDate: { date in
                                if let doc = viewModel.createJournal(for: date) {
                                    router.presentEditor(for: doc)
                                }
                            }
                        )
                    case .timeline:
                        JournalTimelineView(
                            viewModel: viewModel,
                            onSelectDocument: { selectedDocumentForDetail = $0 },
                            onCreateNew: {
                                if let doc = viewModel.createJournal() {
                                    router.presentEditor(for: doc)
                                }
                            }
                        )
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
            .navigationDestination(item: $selectedDocumentForDetail) { document in
                JournalDetailView(
                    document: document,
                    environment: environment,
                    router: router
                )
            }
            .onAppear {
                viewModel.reload()
            }
            .onChange(of: router.dataRevision) { _, _ in
                viewModel.reload()
            }
        }
    }

    private var headerRow: some View {
        HStack(alignment: .center, spacing: DesignTokens.Spacing.sm) {
            Text("tab.journal")
                .font(DesignTokens.Typography.editorialDisplay)
                .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

            Spacer()

            Picker("", selection: $viewModel.displayMode) {
                Image(systemName: "calendar").tag(JournalDisplayMode.calendar)
                Image(systemName: "list.bullet.rectangle").tag(JournalDisplayMode.timeline)
            }
            .pickerStyle(.segmented)
            .frame(width: 108)

            Button {
                if let doc = viewModel.createJournal() {
                    router.presentEditor(for: doc)
                }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(DesignTokens.Colors.paperIvory)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(DesignTokens.Colors.warmBrown))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("home.entry.journal"))
        }
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14))
                .foregroundStyle(DesignTokens.Colors.secondaryText)

            TextField(String(localized: "journal.search.placeholder"), text: $viewModel.searchQuery)
                .textFieldStyle(.plain)
                .font(DesignTokens.Typography.uiBody)
                .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

            if !viewModel.searchQuery.isEmpty {
                Button {
                    viewModel.searchQuery = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(DesignTokens.Colors.mutedMetaText)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                .fill(DesignTokens.Colors.surfaceElevated)
                .overlay(
                    RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                        .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8)
                )
        )
    }

    private var filterPillBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: DesignTokens.Spacing.xs) {
                // Favorites Filter Pill
                Button {
                    viewModel.favoritesOnly.toggle()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: viewModel.favoritesOnly ? "heart.fill" : "heart")
                            .font(.system(size: 11))
                        Text("journal.filter.favorites")
                            .font(DesignTokens.Typography.uiCaption)
                    }
                    .foregroundStyle(viewModel.favoritesOnly ? DesignTokens.Colors.paperIvory : DesignTokens.Colors.inkPrimaryUI)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(
                        Capsule()
                            .fill(viewModel.favoritesOnly ? DesignTokens.Colors.vintageBurgundy : DesignTokens.Colors.surfaceElevated)
                            .overlay(
                                Capsule()
                                    .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: viewModel.favoritesOnly ? 0 : 0.8)
                            )
                    )
                }
                .buttonStyle(.plain)

                // Mood Filter Menu
                Menu {
                    Button {
                        viewModel.selectedMoodFilter = nil
                    } label: {
                        Text("journal.filter.all_moods")
                    }
                    Divider()
                    ForEach(MoodType.allCases, id: \.self) { mood in
                        Button {
                            viewModel.selectedMoodFilter = mood
                        } label: {
                            Text(LocalizedStringKey(mood.localizationKey))
                        }
                    }
                } label: {
                    HStack(spacing: 5) {
                        if let mood = viewModel.selectedMoodFilter {
                            MoodArtworkView(mood: mood, size: 15)
                            Text(LocalizedStringKey(mood.localizationKey))
                                .font(DesignTokens.Typography.uiCaption)
                        } else {
                            Image(systemName: "sparkles")
                                .font(.system(size: 11))
                            Text("journal.meta.mood")
                                .font(DesignTokens.Typography.uiCaption)
                        }
                    }
                    .foregroundStyle(viewModel.selectedMoodFilter != nil ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.inkPrimaryUI)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(
                        Capsule()
                            .fill(DesignTokens.Colors.surfaceElevated)
                            .overlay(
                                Capsule()
                                    .stroke(
                                        viewModel.selectedMoodFilter != nil ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.hairlineDivider,
                                        lineWidth: viewModel.selectedMoodFilter != nil ? 1.2 : 0.8
                                    )
                            )
                    )
                }

                // Tag Filter Pills (if tags exist)
                ForEach(viewModel.allAvailableTags, id: \.self) { tag in
                    let isSelected = viewModel.selectedTagFilter == tag
                    Button {
                        viewModel.selectedTagFilter = isSelected ? nil : tag
                    } label: {
                        Text("#\(tag)")
                            .font(DesignTokens.Typography.monoCaption)
                            .foregroundStyle(isSelected ? DesignTokens.Colors.paperIvory : DesignTokens.Colors.warmBrown)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 7)
                            .background(
                                Capsule()
                                    .fill(isSelected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.surfaceElevated)
                                    .overlay(
                                        Capsule()
                                            .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: isSelected ? 0 : 0.8)
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                }

                if viewModel.hasActiveFilters {
                    Button {
                        viewModel.clearFilters()
                    } label: {
                        Text("journal.filter.clear")
                            .font(DesignTokens.Typography.uiCaption)
                            .foregroundStyle(DesignTokens.Colors.destructiveRust)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 7)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 2)
        }
    }
}
