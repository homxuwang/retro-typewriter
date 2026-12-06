import Foundation
import Observation

@MainActor
@Observable
final class HomeDeskViewModel {
    private(set) var recentDocuments: [Document] = []
    private(set) var lastDraft: Document?
    private(set) var todayMood: MoodType?
    private(set) var selectedTypewriter: TypewriterThemeManifest
    private(set) var activePaper: PaperThemeManifest
    private(set) var writingPromptsEnabled: Bool = true
    var currentPrompt: WritingPrompt

    private let repository: DocumentRepositoryProtocol
    private let themeCatalog: ThemeCatalog
    let fileStorage: FileStorageService

    init(
        repository: DocumentRepositoryProtocol,
        themeCatalog: ThemeCatalog = .shared,
        fileStorage: FileStorageService = .shared
    ) {
        self.repository = repository
        self.themeCatalog = themeCatalog
        self.fileStorage = fileStorage
        self.selectedTypewriter = themeCatalog.typewriter(id: "tw_classic_black")
        self.activePaper = themeCatalog.paper(id: "paper_ivory_plain")
        self.currentPrompt = WritingPromptLibrary.promptOfTheDay()
        reload()
    }

    var timeGreetingKey: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "home.greeting.morning"
        case 12..<18: return "home.greeting.afternoon"
        case 18..<22: return "home.greeting.evening"
        default: return "home.greeting.latenight"
        }
    }

    var formattedTodayDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE · MMM dd, yyyy"
        return formatter.string(from: Date()).uppercased()
    }

    func reload() {
        if let settings = try? repository.fetchOrCreateSettings() {
            selectedTypewriter = themeCatalog.typewriter(id: settings.selectedTypewriterID)
            activePaper = themeCatalog.paper(id: settings.defaultPaperID)
            writingPromptsEnabled = settings.writingPromptsEnabled
        }

        let all = (try? repository.fetchAllDocuments()) ?? []
        recentDocuments = Array(all.prefix(5))
        lastDraft = all.first(where: { !$0.bodyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) ?? all.first

        // Derive today's mood from the most recent journal entry dated today.
        let calendar = Calendar.current
        todayMood = all.first(where: {
            $0.documentType == .journal
                && calendar.isDateInToday($0.documentDate)
                && $0.journalMetadata?.mood != nil
        })?.journalMetadata?.mood
    }

    func shufflePrompt() {
        currentPrompt = WritingPromptLibrary.nextPrompt(after: currentPrompt)
    }

    func selectTypewriter(_ typewriter: TypewriterThemeManifest) {
        selectedTypewriter = typewriter
        if let settings = try? repository.fetchOrCreateSettings() {
            settings.selectedTypewriterID = typewriter.id
            try? repository.save()
        }
    }

    func updateTodayMood(_ mood: MoodType?) {
        todayMood = mood
        let calendar = Calendar.current
        let allJournals = (try? repository.fetchDocuments(ofType: .journal)) ?? []
        if let existingToday = allJournals.first(where: { calendar.isDateInToday($0.documentDate) }) {
            if existingToday.journalMetadata == nil {
                existingToday.journalMetadata = JournalMetadata(documentID: existingToday.id, document: existingToday)
            }
            existingToday.journalMetadata?.mood = mood
            existingToday.updatedAt = Date()
            try? repository.save()
        } else if let mood, let settings = try? repository.fetchOrCreateSettings() {
            _ = try? repository.createDocument(
                type: .journal,
                paperID: settings.defaultPaperID,
                inkID: settings.defaultInkID,
                typewriterID: settings.selectedTypewriterID,
                fontID: settings.defaultFontID,
                documentDate: Date(),
                initialMood: mood,
                promptID: nil
            )
        }
        reload()
    }

    func createDocumentForEditing(
        type: DocumentType,
        promptID: String? = nil
    ) -> Document? {
        guard let settings = try? repository.fetchOrCreateSettings() else { return nil }
        return try? repository.createDocument(
            type: type,
            paperID: settings.defaultPaperID,
            inkID: settings.defaultInkID,
            typewriterID: settings.selectedTypewriterID,
            fontID: settings.defaultFontID,
            documentDate: Date(),
            initialMood: type == .journal ? todayMood : nil,
            promptID: promptID
        )
    }

    func createLetter(from template: LetterTemplateManifest) -> Document? {
        guard let settings = try? repository.fetchOrCreateSettings(),
              let doc = try? repository.createDocument(
                type: .letter,
                paperID: template.defaultPaperID,
                inkID: template.defaultInkID,
                typewriterID: settings.selectedTypewriterID,
                fontID: settings.defaultFontID
              ) else {
            return nil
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
        try? repository.save()
        return doc
    }
}
