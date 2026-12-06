import Foundation
import Observation
import SwiftData

/// Root dependency container for the Retro Typewriter application.
@MainActor
@Observable
final class AppEnvironment {
    let modelContainer: ModelContainer
    let fileStorage: FileStorageService
    let documentRepository: DocumentRepositoryProtocol
    let typewriterEngine: TypewriterEngine
    let entitlementService: EntitlementServiceProtocol
    let appLockService: AppLockService
    let ambientSoundEngine: AmbientSoundEngine
    let cloudSyncService: CloudSyncService

    init(
        inMemory: Bool = false,
        fileStorage: FileStorageService = .shared,
        entitlementService: EntitlementServiceProtocol? = nil
    ) {
        self.fileStorage = fileStorage
        do {
            self.modelContainer = try PersistenceController.makeContainer(inMemory: inMemory)
        } catch {
            // Fallback to in-memory store rather than crashing if disk permissions fail unexpectedly.
            self.modelContainer = try! PersistenceController.makeContainer(inMemory: true)
        }
        self.documentRepository = SwiftDataDocumentRepository(
            modelContext: modelContainer.mainContext,
            fileStorage: fileStorage
        )
        self.typewriterEngine = TypewriterEngine(themeCatalog: .shared)
        self.entitlementService = entitlementService ?? (
            inMemory ? FreeMVPStoreEntitlementService() : StoreKit2EntitlementService()
        )
        self.appLockService = AppLockService()
        self.ambientSoundEngine = AmbientSoundEngine()
        self.cloudSyncService = CloudSyncService()
    }

    func makeEditorViewModel(
        for document: Document? = nil,
        configuration: DocumentEditingConfiguration = .standard
    ) -> TypewriterEditorViewModel {
        TypewriterEditorViewModel(
            repository: documentRepository,
            engine: typewriterEngine,
            fileStorage: fileStorage,
            document: document,
            configuration: configuration
        )
    }

    func makeHomeDeskViewModel() -> HomeDeskViewModel {
        HomeDeskViewModel(
            repository: documentRepository,
            themeCatalog: .shared,
            fileStorage: fileStorage
        )
    }

    func makeJournalViewModel() -> JournalViewModel {
        JournalViewModel(
            repository: documentRepository,
            fileStorage: fileStorage
        )
    }
}
