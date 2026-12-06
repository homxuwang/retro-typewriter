import Foundation
import Observation

enum JournalDisplayMode: String, CaseIterable, Sendable {
    case calendar
    case timeline
}

struct JournalMonthSection: Identifiable {
    let id: String
    let title: String
    let entries: [Document]
}

@MainActor
@Observable
final class JournalViewModel {
    var displayMode: JournalDisplayMode = .calendar
    var displayedMonth: Date = Date()
    var selectedDate: Date = Date()

    // Search & Filters
    var searchQuery: String = ""
    var selectedMoodFilter: MoodType? = nil
    var selectedTagFilter: String? = nil
    var favoritesOnly: Bool = false

    private(set) var allJournals: [Document] = []

    private let repository: DocumentRepositoryProtocol
    let fileStorage: FileStorageService
    private let calendar: Calendar

    init(
        repository: DocumentRepositoryProtocol,
        fileStorage: FileStorageService = .shared,
        calendar: Calendar = .current
    ) {
        self.repository = repository
        self.fileStorage = fileStorage
        self.calendar = calendar
        reload()
    }

    func reload() {
        allJournals = (try? repository.fetchDocuments(ofType: .journal)) ?? []
    }

    var hasActiveFilters: Bool {
        !searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || selectedMoodFilter != nil
            || selectedTagFilter != nil
            || favoritesOnly
    }

    func clearFilters() {
        searchQuery = ""
        selectedMoodFilter = nil
        selectedTagFilter = nil
        favoritesOnly = false
    }

    /// All distinct user-created tags across journal entries sorted alphabetically.
    var allAvailableTags: [String] {
        var set = Set<String>()
        for doc in allJournals {
            for tag in doc.journalMetadata?.tags ?? [] {
                set.insert(tag)
            }
        }
        return set.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    /// Journals matching active search query, mood, tag, and favorite filters.
    var filteredJournals: [Document] {
        Self.filter(
            journals: allJournals,
            query: searchQuery,
            mood: selectedMoodFilter,
            tag: selectedTagFilter,
            favoritesOnly: favoritesOnly
        )
    }

    static func filter(
        journals: [Document],
        query: String,
        mood: MoodType?,
        tag: String?,
        favoritesOnly: Bool
    ) -> [Document] {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return journals.filter { doc in
            if favoritesOnly && !doc.isFavorite {
                return false
            }
            if let mood, doc.journalMetadata?.mood != mood {
                return false
            }
            if let tag {
                let docTags = doc.journalMetadata?.tags ?? []
                if !docTags.contains(where: { $0.caseInsensitiveCompare(tag) == .orderedSame }) {
                    return false
                }
            }
            if !trimmedQuery.isEmpty {
                let inTitle = doc.title.localizedCaseInsensitiveContains(trimmedQuery)
                let inBody = doc.bodyText.localizedCaseInsensitiveContains(trimmedQuery)
                let inTags = (doc.journalMetadata?.tags ?? []).contains(where: {
                    $0.localizedCaseInsensitiveContains(trimmedQuery)
                })
                if !inTitle && !inBody && !inTags {
                    return false
                }
            }
            return true
        }
    }

    /// Entries grouped by Month & Year for the Timeline view.
    var timelineSections: [JournalMonthSection] {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        let keyFormatter = DateFormatter()
        keyFormatter.dateFormat = "yyyy-MM"

        var grouped: [String: (title: String, entries: [Document])] = [:]
        var orderedKeys: [String] = []

        for entry in filteredJournals {
            let key = keyFormatter.string(from: entry.documentDate)
            if grouped[key] == nil {
                orderedKeys.append(key)
                grouped[key] = (formatter.string(from: entry.documentDate), [entry])
            } else {
                grouped[key]?.entries.append(entry)
            }
        }

        return orderedKeys.compactMap { key in
            guard let item = grouped[key] else { return nil }
            return JournalMonthSection(id: key, title: item.title, entries: item.entries)
        }
    }

    /// All entries occurring on a given calendar day (supports multiple journals per day).
    func entries(on day: Date) -> [Document] {
        filteredJournals.filter { calendar.isDate($0.documentDate, inSameDayAs: day) }
    }

    var selectedDayEntries: [Document] {
        entries(on: selectedDate)
    }

    func shiftDisplayedMonth(by deltaMonths: Int) {
        if let updated = calendar.date(byAdding: .month, value: deltaMonths, to: displayedMonth) {
            displayedMonth = updated
        }
    }

    func daysInDisplayedMonthGrid() -> [Date?] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: displayedMonth),
              let dayRange = calendar.range(of: .day, in: .month, for: displayedMonth) else {
            return []
        }

        let firstDay = monthInterval.start
        let weekday = calendar.component(.weekday, from: firstDay)
        let leadingBlanks = (weekday - calendar.firstWeekday + 7) % 7

        var cells: [Date?] = Array(repeating: nil, count: leadingBlanks)
        for day in dayRange {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: firstDay) {
                cells.append(date)
            }
        }
        return cells
    }

    func createJournal(for date: Date = Date()) -> Document? {
        guard let settings = try? repository.fetchOrCreateSettings() else { return nil }
        let created = try? repository.createDocument(
            type: .journal,
            paperID: settings.defaultPaperID,
            inkID: settings.defaultInkID,
            typewriterID: settings.selectedTypewriterID,
            fontID: settings.defaultFontID,
            documentDate: date,
            initialMood: nil,
            promptID: nil
        )
        reload()
        return created
    }

    func toggleFavorite(_ document: Document) {
        document.isFavorite.toggle()
        document.updatedAt = Date()
        try? repository.save()
        reload()
    }

    func duplicate(_ document: Document) -> Document? {
        let copied = try? repository.duplicate(document)
        reload()
        return copied
    }

    func delete(_ document: Document) {
        try? repository.delete(document)
        reload()
    }
}
