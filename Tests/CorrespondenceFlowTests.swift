import SwiftData
import UIKit
import XCTest
@testable import RetroTypewriter

@MainActor
final class CorrespondenceFlowTests: XCTestCase {
    func testThemeCatalogLoadsAllPhase3CorrespondenceAssets() {
        let catalog = ThemeCatalog(bundle: .main)

        XCTAssertGreaterThanOrEqual(catalog.papers.count, 4)
        XCTAssertEqual(catalog.envelopes.count, 4)
        XCTAssertEqual(catalog.waxSeals.count, 3)
        XCTAssertEqual(catalog.stamps.count, 6)
        XCTAssertEqual(catalog.postmarks.count, 3)
        XCTAssertEqual(catalog.letterTemplates.count, 8)
        XCTAssertEqual(catalog.postcardTemplates.count, 5)
    }

    func testLetterTemplateAndThemeSwitchNeverLosesBodyText() throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let repo = SwiftDataDocumentRepository(modelContext: container.mainContext)
        let engine = TypewriterEngine(themeCatalog: .shared)

        let letter = try repo.createDocument(
            type: .letter,
            paperID: "paper_cotton_letter",
            inkID: "ink_classic_black",
            typewriterID: "tw_classic_black",
            fontID: "font_classic_typewriter"
        )
        let vm = TypewriterEditorViewModel(repository: repo, engine: engine, document: letter)
        vm.setLetterRecipient("Dear Future Me,")
        vm.setLetterSender("Homxu")
        vm.setLetterSignature("With warmth,")
        vm.onBodyTextChanged("这是一封写给未来自己的信。\nRemember to keep slowing down.")
        vm.flushAutoSaveNow()

        // Switch across multiple letter templates and paper/ink themes.
        for template in ThemeCatalog.shared.letterTemplates {
            vm.applyLetterTemplate(template)
            XCTAssertEqual(vm.bodyText, "这是一封写给未来自己的信。\nRemember to keep slowing down.")
            XCTAssertEqual(vm.letterRecipient, "Dear Future Me,")
            XCTAssertEqual(vm.letterSender, "Homxu")
            XCTAssertEqual(vm.letterSignature, "With warmth,")
        }

        let reloaded = try XCTUnwrap(try repo.fetchDocument(by: letter.id))
        XCTAssertEqual(reloaded.bodyText, "这是一封写给未来自己的信。\nRemember to keep slowing down.")
        XCTAssertEqual(reloaded.letterMetadata?.recipient, "Dear Future Me,")
    }

    func testPostcardFrontPhotoAndBackMetadataPersistCleanly() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("RetroPostcardTests_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let storage = FileStorageService(baseDirectoryURL: tempDir)
        let container = try PersistenceController.makeContainer(inMemory: true)
        let repo = SwiftDataDocumentRepository(modelContext: container.mainContext, fileStorage: storage)
        let engine = TypewriterEngine(themeCatalog: .shared)

        let postcard = try repo.createDocument(
            type: .postcard,
            paperID: "paper_ivory_plain",
            inkID: "ink_vintage_blue",
            typewriterID: "tw_classic_black",
            fontID: "font_classic_typewriter"
        )
        let vm = TypewriterEditorViewModel(repository: repo, engine: engine, fileStorage: storage, document: postcard)

        let photoData = UIGraphicsImageRenderer(size: CGSize(width: 300, height: 200)).image { ctx in
            UIColor(hex: "#C89999").setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 300, height: 200))
        }.jpegData(compressionQuality: 0.9)!

        vm.setPostcardFrontPhoto(imageData: photoData)
        vm.setPostcardLocation("Kyoto, Japan")
        vm.setPostcardRecipient("Lin")
        vm.setPostcardAddress("123 Vintage Lane\nSan Francisco, CA")
        vm.setPostcardFilter(VintagePhotoFilterKind.warmFilm.rawValue)
        vm.setPostcardStamp("stamp_coastal_lighthouse")
        vm.setPostcardPostmark("postmark_airmail_rect")
        vm.onBodyTextChanged("Wish you were here for autumn tea.")
        vm.flushAutoSaveNow()

        let reloaded = try XCTUnwrap(try repo.fetchDocument(by: postcard.id))
        XCTAssertNotNil(reloaded.postcardMetadata?.frontImageID)
        XCTAssertEqual(reloaded.postcardMetadata?.locationText, "Kyoto, Japan")
        XCTAssertEqual(reloaded.postcardMetadata?.stampID, "stamp_coastal_lighthouse")
        XCTAssertEqual(reloaded.postcardMetadata?.postmarkID, "postmark_airmail_rect")
        XCTAssertEqual(reloaded.bodyText, "Wish you were here for autumn tea.")
    }
}
