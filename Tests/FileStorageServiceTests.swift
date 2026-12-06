import UIKit
import XCTest
@testable import RetroTypewriter

final class FileStorageServiceTests: XCTestCase {
    private var tempDir: URL!
    private var storage: FileStorageService!

    override func setUpWithError() throws {
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("RetroTypewriterStorageTests_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        storage = FileStorageService(baseDirectoryURL: tempDir)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: tempDir)
    }

    private func makeTestImageData(size: CGSize = CGSize(width: 1200, height: 800)) -> Data {
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            UIColor(hex: "#879783").setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
        }
        return image.jpegData(compressionQuality: 0.9)!
    }

    func testSaveLoadAndDeletePhotoAttachment() throws {
        let docID = UUID()
        let saved = try storage.savePhoto(imageData: makeTestImageData(), for: docID)

        XCTAssertTrue(saved.relativeFilePath.hasPrefix(docID.uuidString + "/"))
        XCTAssertEqual(saved.checksum.count, 64)
        XCTAssertNotNil(storage.loadImage(relativePath: saved.relativeFilePath))
        XCTAssertNotNil(storage.loadThumbnail(relativePath: saved.relativeFilePath))

        storage.deleteAttachment(relativePath: saved.relativeFilePath)
        XCTAssertNil(storage.loadImage(relativePath: saved.relativeFilePath))
    }

    func testOrphanedMediaCleanupRespectsValidDocumentsAndAge() throws {
        let validDocID = UUID()
        let orphanDocID = UUID()

        _ = try storage.savePhoto(imageData: makeTestImageData(size: CGSize(width: 200, height: 200)), for: validDocID)
        let orphan = try storage.savePhoto(imageData: makeTestImageData(size: CGSize(width: 200, height: 200)), for: orphanDocID)

        // With 600s minimum age, a freshly created orphan folder is protected.
        let removedProtected = storage.cleanupOrphanedMedia(
            validDocumentIDs: [validDocID],
            minimumAgeSeconds: 600,
            referenceDate: Date()
        )
        XCTAssertEqual(removedProtected, 0)

        // After advancing reference date past threshold, orphan directory is removed while valid doc survives.
        let removedExpired = storage.cleanupOrphanedMedia(
            validDocumentIDs: [validDocID],
            minimumAgeSeconds: 600,
            referenceDate: Date().addingTimeInterval(1200)
        )
        XCTAssertEqual(removedExpired, 1)
        XCTAssertNil(storage.loadImage(relativePath: orphan.relativeFilePath))
        XCTAssertTrue(FileManager.default.fileExists(atPath: storage.mediaRootURL.appendingPathComponent(validDocID.uuidString).path))
    }
}
