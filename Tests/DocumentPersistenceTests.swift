import SwiftData
import XCTest
@testable import RetroTypewriter

@MainActor
final class DocumentPersistenceTests: XCTestCase {
    func testCreateSaveRestoreAndDeleteIsolation() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let repo = SwiftDataDocumentRepository(modelContext: container.mainContext)

        let docA = try repo.createDocument(
            type: .journal,
            paperID: "paper_ivory_plain",
            inkID: "ink_classic_black",
            typewriterID: "tw_classic_black",
            fontID: "font_classic_typewriter"
        )
        let originalSeed = docA.renderSeed
        docA.title = "Rainy Afternoon"
        docA.bodyText = "今天下着细雨，泡了一杯热茶。"
        try repo.save()

        let docB = try repo.createDocument(
            type: .letter,
            paperID: "paper_cream_lined",
            inkID: "ink_vintage_blue",
            typewriterID: "tw_classic_black",
            fontID: "font_classic_typewriter"
        )
        docB.bodyText = "Dear friend,"
        try repo.save()

        // Re-fetch and verify renderSeed and text integrity.
        let fetchedA = try repo.fetchDocument(by: docA.id)
        XCTAssertNotNil(fetchedA)
        XCTAssertEqual(fetchedA?.renderSeed, originalSeed)
        XCTAssertEqual(fetchedA?.bodyText, "今天下着细雨，泡了一杯热茶。")
        XCTAssertNotNil(fetchedA?.journalMetadata)

        // Switching themes must never lose body text.
        fetchedA?.paperID = "paper_cream_lined"
        fetchedA?.inkID = "ink_sepia_brown"
        try repo.save()
        XCTAssertEqual(try repo.fetchDocument(by: docA.id)?.bodyText, "今天下着细雨，泡了一杯热茶。")

        // Deleting docB must not affect docA.
        try repo.delete(docB)
        let remaining = try repo.fetchAllDocuments()
        XCTAssertEqual(remaining.count, 1)
        XCTAssertEqual(remaining.first?.id, docA.id)
    }

    func testSettingsSingletonDefaultsAndPersistence() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let repo = SwiftDataDocumentRepository(modelContext: container.mainContext)

        let settings = try repo.fetchOrCreateSettings()
        XCTAssertEqual(settings.keyboardMode, .system)
        XCTAssertFalse(settings.realisticModeEnabled)
        XCTAssertTrue(settings.soundEnabled)

        settings.keyboardMode = .retroMechanical
        settings.soundVolume = 0.55
        try repo.save()

        let reloaded = try repo.fetchOrCreateSettings()
        XCTAssertEqual(reloaded.keyboardMode, .retroMechanical)
        XCTAssertEqual(reloaded.soundVolume, 0.55, accuracy: 0.001)
    }
}
