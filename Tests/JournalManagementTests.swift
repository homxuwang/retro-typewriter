import SwiftData
import UIKit
import XCTest
@testable import RetroTypewriter

@MainActor
final class JournalManagementTests: XCTestCase {
    private var tempDir: URL!
    private var fileStorage: FileStorageService!

    override func setUpWithError() throws {
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("RetroJournalTests_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        fileStorage = FileStorageService(baseDirectoryURL: tempDir)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: tempDir)
    }

    func testMultipleJournalsSameDaySearchFilterAndDuplicateIsolation() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let repo = SwiftDataDocumentRepository(modelContext: container.mainContext, fileStorage: fileStorage)

        let today = Date()
        let morning = try repo.createDocument(
            type: .journal,
            paperID: "paper_ivory_plain",
            inkID: "ink_classic_black",
            typewriterID: "tw_classic_black",
            fontID: "font_classic_typewriter",
            documentDate: today,
            initialMood: .calm,
            promptID: "prompt_smile"
        )
        morning.title = "晨间手冲咖啡"
        morning.bodyText = "窗外下着小雨，手冲了一杯耶加雪菲。"
        morning.journalMetadata?.weather = .rainy
        morning.journalMetadata?.tags = ["Coffee", "SlowLiving"]
        morning.isFavorite = true

        let night = try repo.createDocument(
            type: .journal,
            paperID: "paper_cream_lined",
            inkID: "ink_sepia_brown",
            typewriterID: "tw_classic_black",
            fontID: "font_classic_typewriter",
            documentDate: today,
            initialMood: .grateful,
            promptID: nil
        )
        night.title = "Evening Walk"
        night.bodyText = "Quiet breeze under the warm street lamps."
        night.journalMetadata?.weather = .windy
        night.journalMetadata?.tags = ["Walk"]
        try repo.save()

        let vm = JournalViewModel(repository: repo, fileStorage: fileStorage)
        XCTAssertEqual(vm.entries(on: today).count, 2, "Multiple journals on the same day must be supported.")

        // Full-text Chinese search
        vm.searchQuery = "耶加雪菲"
        XCTAssertEqual(vm.filteredJournals.map(\.id), [morning.id])

        // Filter by mood
        vm.clearFilters()
        vm.selectedMoodFilter = .grateful
        XCTAssertEqual(vm.filteredJournals.map(\.id), [night.id])

        // Filter by tag & favorites
        vm.clearFilters()
        vm.selectedTagFilter = "SlowLiving"
        vm.favoritesOnly = true
        XCTAssertEqual(vm.filteredJournals.map(\.id), [morning.id])

        // Attach photo to morning entry, duplicate it, then delete original and ensure copy's photo survives
        let sampleImage = UIGraphicsImageRenderer(size: CGSize(width: 120, height: 120)).image { ctx in
            UIColor.brown.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 120, height: 120))
        }.jpegData(compressionQuality: 0.85)!

        let originalAttachment = try repo.addPhotoAttachment(imageData: sampleImage, to: morning)
        let copy = try repo.duplicate(morning)
        XCTAssertNotEqual(copy.id, morning.id)
        XCTAssertEqual(copy.attachments?.count, 1)
        let copyPhotoPath = try XCTUnwrap(copy.attachments?.first?.localFilePath)
        XCTAssertNotEqual(copyPhotoPath, originalAttachment.localFilePath)

        // Delete original entry -> removes original photo folder without touching duplicated entry's photo
        try repo.delete(morning)
        XCTAssertNil(fileStorage.loadImage(relativePath: originalAttachment.localFilePath))
        XCTAssertNotNil(fileStorage.loadImage(relativePath: copyPhotoPath))
    }

    func testWritingPromptLibraryDailyAndRotation() {
        let first = WritingPromptLibrary.promptOfTheDay(for: Date(timeIntervalSince1970: 1_764_600_000))
        let sameDay = WritingPromptLibrary.promptOfTheDay(for: Date(timeIntervalSince1970: 1_764_600_000))
        XCTAssertEqual(first, sameDay)

        let next = WritingPromptLibrary.nextPrompt(after: first)
        XCTAssertNotEqual(first, next)
        XCTAssertEqual(WritingPromptLibrary.prompt(byID: first.id), first)
    }
}
