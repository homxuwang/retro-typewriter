import Foundation
import Observation

enum CloudSyncAvailability: String, Equatable, Sendable {
    case localOnly
    case readyForCloudKitEntitlement
}

/// Optional Local-First iCloud Private Database sync preference & readiness inspector.
/// Default is strictly OFF (Local-First). `RetroSchemaV1` already complies with CloudKit
/// rules (optional relationships, default values, no `@Attribute(.unique)`), so enabling
/// the iCloud capability in Xcode activates private SwiftData CloudKit sync seamlessly.
@MainActor
@Observable
final class CloudSyncService {
    private static let syncOptInKey = "retro.sync.iCloudOptIn"

    var isSyncOptedIn: Bool {
        didSet {
            userDefaults.set(isSyncOptedIn, forKey: Self.syncOptInKey)
        }
    }

    private(set) var availability: CloudSyncAvailability = .localOnly
    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        self.isSyncOptedIn = userDefaults.bool(forKey: Self.syncOptInKey)
        refreshAvailability()
    }

    func refreshAvailability() {
        if FileManager.default.ubiquityIdentityToken != nil {
            availability = .readyForCloudKitEntitlement
        } else {
            availability = .localOnly
        }
    }
}
