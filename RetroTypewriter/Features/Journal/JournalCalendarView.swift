import SwiftUI

/// Vintage paper monthly calendar view showing hand-drawn mood icons per day
/// and supporting multiple journal entries on the same calendar date.
struct JournalCalendarView: View {
    let viewModel: JournalViewModel
    let onSelectDocument: (Document) -> Void
    let onCreateForDate: (Date) -> Void

    private let calendar = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    var body: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            calendarCard
            selectedDaySection
        }
    }

    private var calendarCard: some View {
        VStack(spacing: DesignTokens.Spacing.sm) {
            // Month navigation header
            HStack {
                Button {
                    viewModel.shiftDisplayedMonth(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(DesignTokens.Colors.warmBrown)
                        .frame(width: 40, height: 40)
                }
                .buttonStyle(.plain)

                Spacer()

                Text(formattedMonthTitle)
                    .font(DesignTokens.Typography.editorialSubhead)
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

                Spacer()

                Button {
                    viewModel.shiftDisplayedMonth(by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(DesignTokens.Colors.warmBrown)
                        .frame(width: 40, height: 40)
                }
                .buttonStyle(.plain)
            }

            // Weekday labels
            HStack(spacing: 4) {
                ForEach(orderedWeekdaySymbols, id: \.self) { symbol in
                    Text(symbol)
                        .font(DesignTokens.Typography.monoCaption)
                        .foregroundStyle(DesignTokens.Colors.mutedMetaText)
                        .frame(maxWidth: .infinity)
                }
            }

            // Day cells grid
            let cells = viewModel.daysInDisplayedMonthGrid()
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(Array(cells.enumerated()), id: \.offset) { _, dateOpt in
                    if let date = dateOpt {
                        dayCell(for: date)
                    } else {
                        Color.clear.frame(height: 48)
                    }
                }
            }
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

    private func dayCell(for date: Date) -> some View {
        let dayEntries = viewModel.entries(on: date)
        let isSelected = calendar.isDate(date, inSameDayAs: viewModel.selectedDate)
        let isToday = calendar.isDateInToday(date)
        let dayNumber = calendar.component(.day, from: date)
        let primaryMood = dayEntries.first(where: { $0.journalMetadata?.mood != nil })?.journalMetadata?.mood

        return Button {
            viewModel.selectedDate = date
        } label: {
            VStack(spacing: 3) {
                Text("\(dayNumber)")
                    .font(DesignTokens.Typography.monoCaption.weight(isToday || isSelected ? .semibold : .regular))
                    .foregroundStyle(
                        isSelected
                            ? DesignTokens.Colors.paperIvory
                            : (isToday ? DesignTokens.Colors.vintageBurgundy : DesignTokens.Colors.inkPrimaryUI)
                    )
                    .frame(width: 24, height: 24)
                    .background(
                        Circle()
                            .fill(isSelected ? DesignTokens.Colors.warmBrown : Color.clear)
                    )

                // Mood icon or entry count indicator
                HStack(spacing: 2) {
                    if let mood = primaryMood {
                        MoodArtworkView(mood: mood, size: 15)
                    } else if !dayEntries.isEmpty {
                        Circle()
                            .fill(DesignTokens.Colors.sageAccent)
                            .frame(width: 6, height: 6)
                    } else {
                        Color.clear.frame(width: 6, height: 6)
                    }

                    if dayEntries.count > 1 {
                        Circle()
                            .fill(DesignTokens.Colors.warmBrown.opacity(0.65))
                            .frame(width: 4, height: 4)
                    }
                }
                .frame(height: 16)
            }
            .frame(maxWidth: .infinity, minHeight: 46)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isSelected ? DesignTokens.Colors.warmBrown.opacity(0.08) : Color.clear)
            )
        }
        .buttonStyle(.plain)
    }

    private var selectedDaySection: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            HStack {
                Text(formattedSelectedDate)
                    .font(DesignTokens.Typography.editorialSubhead)
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

                Spacer()

                Button {
                    onCreateForDate(viewModel.selectedDate)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 11, weight: .semibold))
                        Text("journal.calendar.write_day")
                            .font(DesignTokens.Typography.uiCaption.weight(.medium))
                    }
                    .foregroundStyle(DesignTokens.Colors.warmBrown)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(
                        Capsule()
                            .fill(DesignTokens.Colors.surfaceElevated)
                            .overlay(
                                Capsule()
                                    .stroke(DesignTokens.Colors.warmBrown.opacity(0.4), lineWidth: 0.8)
                            )
                    )
                }
                .buttonStyle(.plain)
            }

            let entries = viewModel.selectedDayEntries
            if entries.isEmpty {
                VStack(spacing: 6) {
                    Text("journal.calendar.empty_day")
                        .font(DesignTokens.Typography.uiCallout)
                        .foregroundStyle(DesignTokens.Colors.secondaryText)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, DesignTokens.Spacing.lg)
                .background(
                    RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                        .fill(DesignTokens.Colors.surfaceElevated.opacity(0.7))
                        .overlay(
                            RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                                .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.7)
                        )
                )
            } else {
                ForEach(entries, id: \.id) { entry in
                    JournalEntryCardView(
                        document: entry,
                        fileStorage: viewModel.fileStorage,
                        onTap: { onSelectDocument(entry) }
                    )
                }
            }
        }
    }

    private var formattedMonthTitle: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: viewModel.displayedMonth)
    }

    private var formattedSelectedDate: String {
        viewModel.selectedDate.formatted(date: .long, time: .omitted)
    }

    private var orderedWeekdaySymbols: [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let first = max(0, calendar.firstWeekday - 1)
        return Array(symbols[first...]) + Array(symbols[..<first])
    }
}
