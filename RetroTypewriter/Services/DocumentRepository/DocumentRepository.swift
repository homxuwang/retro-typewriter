import Foundation
import SwiftData

@MainActor
protocol DocumentRepositoryProtocol {
    func fetchAllDocuments() throws -> [Document]
    func fetchMostRecentDocument() throws -> Document?
    func fetchDocument(by id: UUID) throws -> Document?
    func createDocument(
        type: DocumentType,
        paperID: String,
        inkID: String,
        typewriterID: String,
        fontID: String
    ) throws -> Document
    func save() throws
    func delete(_ document: Document) throws
    func fetchOrCreateSettings() throws -> UserSettings
}

@MainActor
final class SwiftDataDocumentRepository: DocumentRepositoryProtocol {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func fetchAllDocuments() throws -> [Document] {
        let descriptor = FetchDescriptor<Document>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        return try modelContext.fetch(descriptor)
    }

    func fetchMostRecentDocument() throws -> Document? {
        var descriptor = FetchDescriptor<Document>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    func fetchDocument(by id: UUID) throws -> Document? {
        let predicate = #Predicate<Document> { $0.id == id }
        var descriptor = FetchDescriptor<Document>(predicate: predicate)
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    func createDocument(
        type: DocumentType = .journal,
        paperID: String,
        inkID: String,
        typewriterID: String,
        fontID: String
    ) throws -> Document {
        let document = Document(
            documentType: type,
            paperID: paperID,
            inkID: inkID,
            typewriterID: typewriterID,
            fontID: fontID
        )

        switch type {
        case .journal:
            document.journalMetadata = JournalMetadata(documentID: document.id, document: document)
        case .letter:
            document.letterMetadata = LetterMetadata(documentID: document.id, document: document)
        case .postcard:
            document.postcardMetadata = PostcardMetadata(documentID: document.id, document: document)
        }

        modelContext.insert(document)
        try modelContext.save()
        return document
    }

    func save() throws {
        if modelContext.hasChanges {
            try modelContext.save()
        }
    }

    func delete(_ document: Document) throws {
        modelContext.delete(document)
        try modelContext.save()
    }

    func fetchOrCreateSettings() throws -> UserSettings {
        let targetID = "singleton"
        let predicate = #Predicate<UserSettings> { $0.id == targetID }
        var descriptor = FetchDescriptor<UserSettings>(predicate: predicate)
        descriptor.fetchLimit = 1

        if let existing = try modelContext.fetch(descriptor).first {
            return existing
        }

        let created = UserSettings(id: targetID)
        modelContext.insert(created)
        try modelContext.save()
        return created
    }
}
