import Foundation
import SwiftData

@MainActor
protocol DocumentRepositoryProtocol {
    func fetchAllDocuments() throws -> [Document]
    func fetchDocuments(ofType type: DocumentType) throws -> [Document]
    func fetchMostRecentDocument() throws -> Document?
    func fetchDocument(by id: UUID) throws -> Document?
    func createDocument(
        type: DocumentType,
        paperID: String,
        inkID: String,
        typewriterID: String,
        fontID: String,
        documentDate: Date,
        initialMood: MoodType?,
        promptID: String?
    ) throws -> Document
    func duplicate(_ document: Document) throws -> Document
    func addPhotoAttachment(imageData: Data, to document: Document) throws -> DocumentAttachment
    func removeAttachment(_ attachment: DocumentAttachment, from document: Document) throws
    func addDecoration(
        assetID: String,
        pageIndex: Int,
        normalizedX: Double,
        normalizedY: Double,
        to document: Document
    ) throws -> DecorationPlacement
    func removeDecoration(_ decoration: DecorationPlacement, from document: Document) throws
    func save() throws
    func delete(_ document: Document) throws
    func fetchOrCreateSettings() throws -> UserSettings
    func cleanupOrphanedMedia()
}

extension DocumentRepositoryProtocol {
    func createDocument(
        type: DocumentType = .journal,
        paperID: String,
        inkID: String,
        typewriterID: String,
        fontID: String
    ) throws -> Document {
        try createDocument(
            type: type,
            paperID: paperID,
            inkID: inkID,
            typewriterID: typewriterID,
            fontID: fontID,
            documentDate: Date(),
            initialMood: nil,
            promptID: nil
        )
    }
}

@MainActor
final class SwiftDataDocumentRepository: DocumentRepositoryProtocol {
    private let modelContext: ModelContext
    private let fileStorage: FileStorageService

    init(modelContext: ModelContext, fileStorage: FileStorageService = .shared) {
        self.modelContext = modelContext
        self.fileStorage = fileStorage
    }

    func fetchAllDocuments() throws -> [Document] {
        let descriptor = FetchDescriptor<Document>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        return try modelContext.fetch(descriptor)
    }

    func fetchDocuments(ofType type: DocumentType) throws -> [Document] {
        let rawType = type.rawValue
        let predicate = #Predicate<Document> { $0.documentTypeRaw == rawType }
        let descriptor = FetchDescriptor<Document>(
            predicate: predicate,
            sortBy: [
                SortDescriptor(\.documentDate, order: .reverse),
                SortDescriptor(\.updatedAt, order: .reverse)
            ]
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
        fontID: String,
        documentDate: Date = Date(),
        initialMood: MoodType? = nil,
        promptID: String? = nil
    ) throws -> Document {
        let document = Document(
            documentType: type,
            documentDate: documentDate,
            paperID: paperID,
            inkID: inkID,
            typewriterID: typewriterID,
            fontID: fontID
        )

        switch type {
        case .journal:
            document.journalMetadata = JournalMetadata(
                documentID: document.id,
                mood: initialMood,
                promptID: promptID,
                document: document
            )
        case .letter:
            document.letterMetadata = LetterMetadata(documentID: document.id, document: document)
        case .postcard:
            document.postcardMetadata = PostcardMetadata(documentID: document.id, document: document)
        }

        modelContext.insert(document)
        try modelContext.save()
        return document
    }

    func duplicate(_ document: Document) throws -> Document {
        let copy = Document(
            documentType: document.documentType,
            title: document.title.isEmpty ? "" : "\(document.title) (Copy)",
            bodyText: document.bodyText,
            createdAt: Date(),
            updatedAt: Date(),
            documentDate: document.documentDate,
            status: document.status,
            isFavorite: false,
            themeID: document.themeID,
            paperID: document.paperID,
            inkID: document.inkID,
            typewriterID: document.typewriterID,
            fontID: document.fontID,
            renderSeed: document.renderSeed
        )

        if let jm = document.journalMetadata {
            copy.journalMetadata = JournalMetadata(
                documentID: copy.id,
                mood: jm.mood,
                weather: jm.weather,
                tags: jm.tags,
                promptID: jm.promptID,
                document: copy
            )
        } else if let lm = document.letterMetadata {
            copy.letterMetadata = LetterMetadata(
                documentID: copy.id,
                templateID: lm.templateID,
                recipient: lm.recipient,
                sender: lm.sender,
                signature: lm.signature,
                envelopeID: lm.envelopeID,
                waxSealID: lm.waxSealID,
                stampID: lm.stampID,
                document: copy
            )
        } else if let pm = document.postcardMetadata {
            copy.postcardMetadata = PostcardMetadata(
                documentID: copy.id,
                layoutID: pm.layoutID,
                locationText: pm.locationText,
                recipient: pm.recipient,
                addressText: pm.addressText,
                filterID: pm.filterID,
                stampID: pm.stampID,
                postmarkID: pm.postmarkID,
                document: copy
            )
        }

        modelContext.insert(copy)

        // Duplicate physical media files safely into the copied document's own directory.
        let existingAttachments = (document.attachments ?? []).sorted(by: { $0.sortOrder < $1.sortOrder })
        var duplicatedAttachments: [DocumentAttachment] = []
        for attachment in existingAttachments {
            if let copiedRelativePath = try? fileStorage.copyAttachment(from: attachment.localFilePath, toDocumentID: copy.id) {
                let cloned = DocumentAttachment(
                    documentID: copy.id,
                    assetType: .photo,
                    localFilePath: copiedRelativePath,
                    checksum: attachment.checksum,
                    sortOrder: attachment.sortOrder,
                    document: copy
                )
                modelContext.insert(cloned)
                duplicatedAttachments.append(cloned)
            }
        }
        if !duplicatedAttachments.isEmpty {
            copy.attachments = duplicatedAttachments
        }

        let existingDecorations = (document.decorations ?? []).sorted(by: { $0.zIndex < $1.zIndex })
        var duplicatedDecorations: [DecorationPlacement] = []
        for dec in existingDecorations {
            let cloned = DecorationPlacement(
                documentID: copy.id,
                assetID: dec.assetID,
                pageIndex: dec.pageIndex,
                normalizedX: dec.normalizedX,
                normalizedY: dec.normalizedY,
                scale: dec.scale,
                rotation: dec.rotation,
                zIndex: dec.zIndex,
                document: copy
            )
            modelContext.insert(cloned)
            duplicatedDecorations.append(cloned)
        }
        if !duplicatedDecorations.isEmpty {
            copy.decorations = duplicatedDecorations
        }

        try modelContext.save()
        return copy
    }

    func addPhotoAttachment(imageData: Data, to document: Document) throws -> DocumentAttachment {
        let saved = try fileStorage.savePhoto(imageData: imageData, for: document.id)
        let currentCount = document.attachments?.count ?? 0
        let metadataJSON = "{\"width\":\(saved.pixelWidth),\"height\":\(saved.pixelHeight)}"
        let attachment = DocumentAttachment(
            id: saved.attachmentID,
            documentID: document.id,
            assetType: .photo,
            localFilePath: saved.relativeFilePath,
            checksum: saved.checksum,
            metadataJSON: metadataJSON,
            sortOrder: currentCount,
            document: document
        )
        modelContext.insert(attachment)
        if document.attachments == nil {
            document.attachments = [attachment]
        } else {
            document.attachments?.append(attachment)
        }
        document.updatedAt = Date()
        try modelContext.save()
        return attachment
    }

    func removeAttachment(_ attachment: DocumentAttachment, from document: Document) throws {
        let pathToDelete = attachment.localFilePath
        document.attachments?.removeAll(where: { $0.id == attachment.id })
        modelContext.delete(attachment)
        document.updatedAt = Date()
        try modelContext.save()
        // Two-phase safe cleanup: remove disk file only after database commit succeeds.
        fileStorage.deleteAttachment(relativePath: pathToDelete)
    }

    func addDecoration(
        assetID: String,
        pageIndex: Int = 0,
        normalizedX: Double = 0.78,
        normalizedY: Double = 0.22,
        to document: Document
    ) throws -> DecorationPlacement {
        let nextZ = ((document.decorations ?? []).map(\.zIndex).max() ?? -1) + 1
        let placement = DecorationPlacement(
            documentID: document.id,
            assetID: assetID,
            pageIndex: pageIndex,
            normalizedX: DecorationPlacementSnapshot.clampCoordinate(normalizedX),
            normalizedY: DecorationPlacementSnapshot.clampCoordinate(normalizedY),
            scale: 1.0,
            rotation: 0.0,
            zIndex: nextZ,
            document: document
        )
        modelContext.insert(placement)
        if document.decorations == nil {
            document.decorations = [placement]
        } else {
            document.decorations?.append(placement)
        }
        document.updatedAt = Date()
        try modelContext.save()
        return placement
    }

    func removeDecoration(_ decoration: DecorationPlacement, from document: Document) throws {
        document.decorations?.removeAll(where: { $0.id == decoration.id })
        modelContext.delete(decoration)
        document.updatedAt = Date()
        try modelContext.save()
    }

    func save() throws {
        if modelContext.hasChanges {
            try modelContext.save()
        }
    }

    func delete(_ document: Document) throws {
        let documentID = document.id
        modelContext.delete(document)
        try modelContext.save()
        // Two-phase safe cleanup: delete sandbox media directory only after DB commit succeeds.
        fileStorage.deleteMediaDirectory(for: documentID)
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

    func cleanupOrphanedMedia() {
        guard let allDocs = try? fetchAllDocuments() else { return }
        let validIDs = Set(allDocs.map(\.id))
        let storage = fileStorage
        Task.detached(priority: .utility) {
            storage.cleanupOrphanedMedia(validDocumentIDs: validIDs)
        }
    }
}
