import Foundation
import SwiftData

/// Versioned SwiftData schema v1.0.0 aligned with Docs/DATA_MODEL.md.
/// Uses optional relationships and avoids `@Attribute(.unique)` for future CloudKit compatibility.
enum RetroSchemaV1: VersionedSchema {
    static var versionIdentifier = Schema.Version(1, 0, 0)

    static var models: [any PersistentModel.Type] {
        [
            Document.self,
            JournalMetadata.self,
            LetterMetadata.self,
            PostcardMetadata.self,
            DocumentAttachment.self,
            DecorationPlacement.self,
            UserSettings.self
        ]
    }

    @Model
    final class Document {
        var id: UUID = UUID()
        var documentTypeRaw: String = DocumentType.journal.rawValue
        var title: String = ""
        var bodyText: String = ""
        var createdAt: Date = Date()
        var updatedAt: Date = Date()
        var documentDate: Date = Date()
        var statusRaw: String = DocumentStatus.draft.rawValue
        var isFavorite: Bool = false
        var themeID: String = "theme_default"
        var paperID: String = "paper_ivory_plain"
        var inkID: String = "ink_classic_black"
        var typewriterID: String = "tw_classic_black"
        var fontID: String = "font_classic_typewriter"
        var renderSeed: Int64 = InkGlyphProfile.generateInitialSeed()
        var schemaVersion: Int = 1

        @Relationship(deleteRule: .cascade, inverse: \JournalMetadata.document)
        var journalMetadata: JournalMetadata?

        @Relationship(deleteRule: .cascade, inverse: \LetterMetadata.document)
        var letterMetadata: LetterMetadata?

        @Relationship(deleteRule: .cascade, inverse: \PostcardMetadata.document)
        var postcardMetadata: PostcardMetadata?

        @Relationship(deleteRule: .cascade, inverse: \DocumentAttachment.document)
        var attachments: [DocumentAttachment]?

        @Relationship(deleteRule: .cascade, inverse: \DecorationPlacement.document)
        var decorations: [DecorationPlacement]?

        init(
            id: UUID = UUID(),
            documentType: DocumentType = .journal,
            title: String = "",
            bodyText: String = "",
            createdAt: Date = Date(),
            updatedAt: Date = Date(),
            documentDate: Date = Date(),
            status: DocumentStatus = .draft,
            isFavorite: Bool = false,
            themeID: String = "theme_default",
            paperID: String = "paper_ivory_plain",
            inkID: String = "ink_classic_black",
            typewriterID: String = "tw_classic_black",
            fontID: String = "font_classic_typewriter",
            renderSeed: Int64 = InkGlyphProfile.generateInitialSeed(),
            schemaVersion: Int = 1
        ) {
            self.id = id
            self.documentTypeRaw = documentType.rawValue
            self.title = title
            self.bodyText = bodyText
            self.createdAt = createdAt
            self.updatedAt = updatedAt
            self.documentDate = documentDate
            self.statusRaw = status.rawValue
            self.isFavorite = isFavorite
            self.themeID = themeID
            self.paperID = paperID
            self.inkID = inkID
            self.typewriterID = typewriterID
            self.fontID = fontID
            self.renderSeed = renderSeed == 0 ? InkGlyphProfile.generateInitialSeed() : renderSeed
            self.schemaVersion = schemaVersion
        }

        var documentType: DocumentType {
            get { DocumentType(rawValue: documentTypeRaw) ?? .journal }
            set { documentTypeRaw = newValue.rawValue }
        }

        var status: DocumentStatus {
            get { DocumentStatus(rawValue: statusRaw) ?? .draft }
            set { statusRaw = newValue.rawValue }
        }

        var unsignedRenderSeed: UInt64 {
            UInt64(bitPattern: renderSeed)
        }
    }

    @Model
    final class JournalMetadata {
        var documentID: UUID = UUID()
        var moodRaw: String?
        var weatherRaw: String?
        var tags: [String] = []
        var promptID: String?
        var document: Document?

        init(
            documentID: UUID,
            mood: MoodType? = nil,
            weather: WeatherType? = nil,
            tags: [String] = [],
            promptID: String? = nil,
            document: Document? = nil
        ) {
            self.documentID = documentID
            self.moodRaw = mood?.rawValue
            self.weatherRaw = weather?.rawValue
            self.tags = tags
            self.promptID = promptID
            self.document = document
        }

        var mood: MoodType? {
            get { moodRaw.flatMap(MoodType.init(rawValue:)) }
            set { moodRaw = newValue?.rawValue }
        }

        var weather: WeatherType? {
            get { weatherRaw.flatMap(WeatherType.init(rawValue:)) }
            set { weatherRaw = newValue?.rawValue }
        }
    }

    @Model
    final class LetterMetadata {
        var documentID: UUID = UUID()
        var templateID: String = "tpl_blank"
        var recipient: String = ""
        var sender: String = ""
        var signature: String = ""
        var envelopeID: String = "env_kraft_classic"
        var waxSealID: String = "seal_burgundy_rose"
        var stampID: String?
        var sealedAt: Date?
        var unlockAt: Date?
        var document: Document?

        init(
            documentID: UUID,
            templateID: String = "tpl_blank",
            recipient: String = "",
            sender: String = "",
            signature: String = "",
            envelopeID: String = "env_kraft_classic",
            waxSealID: String = "seal_burgundy_rose",
            stampID: String? = nil,
            sealedAt: Date? = nil,
            unlockAt: Date? = nil,
            document: Document? = nil
        ) {
            self.documentID = documentID
            self.templateID = templateID
            self.recipient = recipient
            self.sender = sender
            self.signature = signature
            self.envelopeID = envelopeID
            self.waxSealID = waxSealID
            self.stampID = stampID
            self.sealedAt = sealedAt
            self.unlockAt = unlockAt
            self.document = document
        }
    }

    @Model
    final class PostcardMetadata {
        var documentID: UUID = UUID()
        var layoutID: String = "pc_classic"
        var locationText: String = ""
        var recipient: String = ""
        var addressText: String = ""
        var frontImageID: UUID?
        var filterID: String = "none"
        var stampID: String = "stamp_botanical_fern"
        var postmarkID: String = "postmark_circle_waves"
        var document: Document?

        init(
            documentID: UUID,
            layoutID: String = "pc_classic",
            locationText: String = "",
            recipient: String = "",
            addressText: String = "",
            frontImageID: UUID? = nil,
            filterID: String = "none",
            stampID: String = "stamp_botanical_fern",
            postmarkID: String = "postmark_circle_waves",
            document: Document? = nil
        ) {
            self.documentID = documentID
            self.layoutID = layoutID
            self.locationText = locationText
            self.recipient = recipient
            self.addressText = addressText
            self.frontImageID = frontImageID
            self.filterID = filterID
            self.stampID = stampID
            self.postmarkID = postmarkID
            self.document = document
        }
    }

    @Model
    final class DocumentAttachment {
        var id: UUID = UUID()
        var documentID: UUID = UUID()
        var assetTypeRaw: String = AttachmentAssetType.photo.rawValue
        var localFilePath: String = ""
        var checksum: String = ""
        var createdAt: Date = Date()
        var metadataJSON: String?
        var sortOrder: Int = 0
        var document: Document?

        init(
            id: UUID = UUID(),
            documentID: UUID,
            assetType: AttachmentAssetType = .photo,
            localFilePath: String,
            checksum: String = "",
            createdAt: Date = Date(),
            metadataJSON: String? = nil,
            sortOrder: Int = 0,
            document: Document? = nil
        ) {
            self.id = id
            self.documentID = documentID
            self.assetTypeRaw = assetType.rawValue
            self.localFilePath = localFilePath
            self.checksum = checksum
            self.createdAt = createdAt
            self.metadataJSON = metadataJSON
            self.sortOrder = sortOrder
            self.document = document
        }
    }

    @Model
    final class DecorationPlacement {
        var id: UUID = UUID()
        var documentID: UUID = UUID()
        var assetID: String = ""
        var pageIndex: Int = 0
        var normalizedX: Double = 0.5
        var normalizedY: Double = 0.5
        var scale: Double = 1.0
        var rotation: Double = 0.0
        var zIndex: Int = 0
        var document: Document?

        init(
            id: UUID = UUID(),
            documentID: UUID,
            assetID: String,
            pageIndex: Int = 0,
            normalizedX: Double = 0.5,
            normalizedY: Double = 0.5,
            scale: Double = 1.0,
            rotation: Double = 0.0,
            zIndex: Int = 0,
            document: Document? = nil
        ) {
            self.id = id
            self.documentID = documentID
            self.assetID = assetID
            self.pageIndex = pageIndex
            self.normalizedX = normalizedX
            self.normalizedY = normalizedY
            self.scale = scale
            self.rotation = rotation
            self.zIndex = zIndex
            self.document = document
        }
    }

    @Model
    final class UserSettings {
        var id: String = "singleton"
        var selectedTypewriterID: String = "tw_classic_black"
        var defaultPaperID: String = "paper_ivory_plain"
        var defaultInkID: String = "ink_classic_black"
        var defaultFontID: String = "font_classic_typewriter"
        var soundEnabled: Bool = true
        var soundVolume: Double = 0.8
        var hapticsEnabled: Bool = true
        var keyboardModeRaw: String = KeyboardMode.system.rawValue
        var realisticModeEnabled: Bool = false
        var writingPromptsEnabled: Bool = true
        var locale: String = "system"
        var appearanceRaw: String = AppAppearance.system.rawValue
        var hasCompletedOnboarding: Bool = false

        init(id: String = "singleton") {
            self.id = id
        }

        var keyboardMode: KeyboardMode {
            get { KeyboardMode(rawValue: keyboardModeRaw) ?? .system }
            set { keyboardModeRaw = newValue.rawValue }
        }

        var appearance: AppAppearance {
            get { AppAppearance(rawValue: appearanceRaw) ?? .system }
            set { appearanceRaw = newValue.rawValue }
        }
    }
}

enum RetroMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [RetroSchemaV1.self]
    }

    static var stages: [MigrationStage] {
        []
    }
}

typealias Document = RetroSchemaV1.Document
typealias JournalMetadata = RetroSchemaV1.JournalMetadata
typealias LetterMetadata = RetroSchemaV1.LetterMetadata
typealias PostcardMetadata = RetroSchemaV1.PostcardMetadata
typealias DocumentAttachment = RetroSchemaV1.DocumentAttachment
typealias DecorationPlacement = RetroSchemaV1.DecorationPlacement
typealias UserSettings = RetroSchemaV1.UserSettings
