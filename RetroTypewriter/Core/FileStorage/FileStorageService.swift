import CryptoKit
import Foundation
import UIKit

struct StoredPhotoResult: Sendable {
    let attachmentID: UUID
    let relativeFilePath: String
    let thumbnailRelativePath: String
    let checksum: String
    let pixelWidth: Int
    let pixelHeight: Int
}

enum FileStorageError: Error, LocalizedError {
    case invalidImageData
    case encodingFailed

    var errorDescription: String? {
        switch self {
        case .invalidImageData:
            return "Unable to decode selected image."
        case .encodingFailed:
            return "Unable to compress image for local storage."
        }
    }
}

/// Manages local-first sandbox media storage under `<Application Support>/RetroTypewriter/Media/`.
/// - Never stores large binary blobs inside SwiftData.
/// - Stores relative paths so iOS container UUID updates never break attachments.
/// - Re-renders through `UIGraphicsImageRenderer` to normalize orientation and strip GPS/EXIF metadata.
final class FileStorageService: @unchecked Sendable {
    static let shared = FileStorageService()

    private let fileManager: FileManager
    let mediaRootURL: URL

    init(baseDirectoryURL: URL? = nil, fileManager: FileManager = .default) {
        self.fileManager = fileManager
        if let baseDirectoryURL {
            self.mediaRootURL = baseDirectoryURL.appendingPathComponent("Media", isDirectory: true)
        } else {
            let appSupport = (try? fileManager.url(
                for: .applicationSupportDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            )) ?? fileManager.temporaryDirectory
            self.mediaRootURL = appSupport
                .appendingPathComponent("RetroTypewriter", isDirectory: true)
                .appendingPathComponent("Media", isDirectory: true)
        }
        ensureDirectoryExists(at: mediaRootURL)
    }

    /// Saves a picked photo into `<Media>/<documentID>/<attachmentID>.jpg` and generates a `_thumb.jpg`.
    func savePhoto(
        imageData: Data,
        for documentID: UUID,
        maxLongEdge: CGFloat = 2_400,
        thumbnailLongEdge: CGFloat = 480
    ) throws -> StoredPhotoResult {
        guard let originalImage = UIImage(data: imageData) else {
            throw FileStorageError.invalidImageData
        }

        let normalizedImage = resizeAndStripMetadata(image: originalImage, maxLongEdge: maxLongEdge)
        let thumbnailImage = resizeAndStripMetadata(image: normalizedImage, maxLongEdge: thumbnailLongEdge)

        guard let mainJPEG = normalizedImage.jpegData(compressionQuality: 0.85),
              let thumbJPEG = thumbnailImage.jpegData(compressionQuality: 0.78) else {
            throw FileStorageError.encodingFailed
        }

        let attachmentID = UUID()
        let docFolderName = documentID.uuidString
        let docDirectory = mediaRootURL.appendingPathComponent(docFolderName, isDirectory: true)
        ensureDirectoryExists(at: docDirectory)

        let mainFilename = "\(attachmentID.uuidString).jpg"
        let thumbFilename = "\(attachmentID.uuidString)_thumb.jpg"

        let mainURL = docDirectory.appendingPathComponent(mainFilename)
        let thumbURL = docDirectory.appendingPathComponent(thumbFilename)

        try mainJPEG.write(to: mainURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        try thumbJPEG.write(to: thumbURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])

        let digest = SHA256.hash(data: mainJPEG)
        let checksum = digest.map { String(format: "%02x", $0) }.joined()

        return StoredPhotoResult(
            attachmentID: attachmentID,
            relativeFilePath: "\(docFolderName)/\(mainFilename)",
            thumbnailRelativePath: "\(docFolderName)/\(thumbFilename)",
            checksum: checksum,
            pixelWidth: Int(normalizedImage.size.width * normalizedImage.scale),
            pixelHeight: Int(normalizedImage.size.height * normalizedImage.scale)
        )
    }

    /// Copies an existing attachment file into a duplicated document's media directory.
    func copyAttachment(from relativePath: String, toDocumentID targetDocumentID: UUID) throws -> String {
        let sourceURL = absoluteURL(for: relativePath)
        let data = try Data(contentsOf: sourceURL)
        let saved = try savePhoto(imageData: data, for: targetDocumentID)
        return saved.relativeFilePath
    }

    func absoluteURL(for relativePath: String) -> URL {
        mediaRootURL.appendingPathComponent(relativePath)
    }

    func thumbnailRelativePath(for mainRelativePath: String) -> String {
        if mainRelativePath.hasSuffix(".jpg") {
            return String(mainRelativePath.dropLast(4)) + "_thumb.jpg"
        }
        return mainRelativePath
    }

    func loadImage(relativePath: String) -> UIImage? {
        let url = absoluteURL(for: relativePath)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    func loadThumbnail(relativePath: String) -> UIImage? {
        let thumbPath = thumbnailRelativePath(for: relativePath)
        if let thumb = loadImage(relativePath: thumbPath) {
            return thumb
        }
        return loadImage(relativePath: relativePath)
    }

    func deleteAttachment(relativePath: String) {
        let mainURL = absoluteURL(for: relativePath)
        let thumbURL = absoluteURL(for: thumbnailRelativePath(for: relativePath))
        try? fileManager.removeItem(at: mainURL)
        try? fileManager.removeItem(at: thumbURL)
    }

    func deleteMediaDirectory(for documentID: UUID) {
        let docDirectory = mediaRootURL.appendingPathComponent(documentID.uuidString, isDirectory: true)
        if fileManager.fileExists(atPath: docDirectory.path) {
            try? fileManager.removeItem(at: docDirectory)
        }
    }

    /// Removes orphaned document media folders left behind by unexpected crashes,
    /// skipping folders newer than `minimumAgeSeconds` to protect active unsaved drafts.
    @discardableResult
    func cleanupOrphanedMedia(
        validDocumentIDs: Set<UUID>,
        minimumAgeSeconds: TimeInterval = 600,
        referenceDate: Date = Date()
    ) -> Int {
        guard let items = try? fileManager.contentsOfDirectory(
            at: mediaRootURL,
            includingPropertiesForKeys: [.creationDateKey, .isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else {
            return 0
        }

        var removedCount = 0
        for itemURL in items {
            let values = try? itemURL.resourceValues(forKeys: [.creationDateKey, .isDirectoryKey])
            guard values?.isDirectory == true else { continue }
            guard let folderUUID = UUID(uuidString: itemURL.lastPathComponent) else { continue }
            guard !validDocumentIDs.contains(folderUUID) else { continue }

            if let created = values?.creationDate,
               referenceDate.timeIntervalSince(created) < minimumAgeSeconds {
                continue
            }

            if (try? fileManager.removeItem(at: itemURL)) != nil {
                removedCount += 1
            }
        }
        return removedCount
    }

    // MARK: - Private Helpers

    private func ensureDirectoryExists(at url: URL) {
        if !fileManager.fileExists(atPath: url.path) {
            try? fileManager.createDirectory(at: url, withIntermediateDirectories: true)
        }
    }

    private func resizeAndStripMetadata(image: UIImage, maxLongEdge: CGFloat) -> UIImage {
        let originalSize = image.size
        guard originalSize.width > 0, originalSize.height > 0 else { return image }

        let longEdge = max(originalSize.width, originalSize.height)
        let ratio = longEdge > maxLongEdge ? (maxLongEdge / longEdge) : 1.0
        let targetSize = CGSize(
            width: max(1, floor(originalSize.width * ratio)),
            height: max(1, floor(originalSize.height * ratio))
        )

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: targetSize, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
    }
}
