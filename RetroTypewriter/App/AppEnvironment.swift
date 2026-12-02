import Foundation
import Observation
import SwiftData

/// Root dependency container for the Retro Typewriter application.
@MainActor
@Observable
final class AppEnvironment {
    let modelContainer: ModelContainer
    let documentRepository: DocumentRepositoryProtocol
    let typewriterEngine: TypewriterEngine

    init(inMemory: Bool = false) {
        do {
            self.modelContainer = try PersistenceController.makeContainer(inMemory: inMemory)
        } catch {
            // Fallback to in-memory store rather than crashing if disk permissions fail unexpectedly.
            self.modelContainer = try! PersistenceController.makeContainer(inMemory: true)
        }
        self.documentRepository = SwiftDataDocumentRepository(modelContext: modelContainer.mainContext)
        self.typewriterEngine = TypewriterEngine(themeCatalog: .shared)
    }

    func makeEditorViewModel(configuration: DocumentEditingConfiguration = .standard) -> TypewriterEditorViewModel {
        TypewriterEditorViewModel(
            repository: documentRepository,
            engine: typewriterEngine,
            configuration: configuration
        )
    }
}
