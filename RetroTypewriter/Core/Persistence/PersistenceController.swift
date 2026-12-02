import Foundation
import SwiftData

/// Builds and configures the local-first SwiftData container.
/// Supports persistent on-disk storage with iOS file protection and in-memory containers for tests.
enum PersistenceController {
    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema(versionedSchema: RetroSchemaV1.self)

        if inMemory {
            let config = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: true,
                cloudKitDatabase: .none
            )
            return try ModelContainer(
                for: schema,
                migrationPlan: RetroMigrationPlan.self,
                configurations: [config]
            )
        }

        let storeURL = try storeFileURL()
        let config = ModelConfiguration(
            schema: schema,
            url: storeURL,
            allowsSave: true,
            cloudKitDatabase: .none
        )

        let container = try ModelContainer(
            for: schema,
            migrationPlan: RetroMigrationPlan.self,
            configurations: [config]
        )
        applyFileProtection(at: storeURL)
        return container
    }

    static func storeFileURL() throws -> URL {
        let fileManager = FileManager.default
        let appSupport = try fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let directory = appSupport.appendingPathComponent("RetroTypewriter", isDirectory: true)
        if !fileManager.fileExists(atPath: directory.path) {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        return directory.appendingPathComponent("RetroTypewriter.store")
    }

    private static func applyFileProtection(at url: URL) {
        let fileManager = FileManager.default
        let attrs: [FileAttributeKey: Any] = [
            .protectionKey: FileProtectionType.completeUntilFirstUserAuthentication
        ]
        try? fileManager.setAttributes(attrs, ofItemAtPath: url.path)
    }
}
