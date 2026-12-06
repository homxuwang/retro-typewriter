import Foundation

/// Subscription/entitlement tiers reserved for StoreKit 2 expansion post-MVP.
enum EntitlementTier: String, Codable, Sendable {
    case free
    case pro
}

struct EntitlementStatus: Equatable, Sendable {
    let tier: EntitlementTier
    let unlockedPackIDs: Set<String>
    let lastVerifiedAt: Date?

    static let mvpFree = EntitlementStatus(
        tier: .free,
        unlockedPackIDs: [],
        lastVerifiedAt: nil
    )
}

/// Clean StoreKit 2 entitlement boundary decoupled from UI views and editors.
/// Product guarantee: existing user journals, letters, and postcards are NEVER paywalled.
@MainActor
protocol EntitlementServiceProtocol: Sendable {
    var status: EntitlementStatus { get }
    func canUseAsset(_ descriptor: any AssetDescriptorProtocol) -> Bool
    func canEditExistingDocument(_ document: Document) -> Bool
    func refreshEntitlements() async
    func restorePurchases() async throws
}

/// MVP offline-first implementation where all bundled MVP themes, fonts, and stickers
/// are free and unlocked with zero paywall interruptions during writing.
@MainActor
final class FreeMVPStoreEntitlementService: EntitlementServiceProtocol {
    private(set) var status: EntitlementStatus = .mvpFree

    func canUseAsset(_ descriptor: any AssetDescriptorProtocol) -> Bool {
        if descriptor.isFree || !descriptor.isPro {
            return true
        }
        return status.tier == .pro || status.unlockedPackIDs.contains(descriptor.id)
    }

    func canEditExistingDocument(_ document: Document) -> Bool {
        // Hard product invariant: user's own created works are always readable, editable, and exportable.
        true
    }

    func refreshEntitlements() async {
        // StoreKit 2 Transaction.currentEntitlements hook reserved for v1.1 Pro packs.
    }

    func restorePurchases() async throws {
        // StoreKit 2 AppStore.sync() hook reserved for v1.1 Pro packs.
    }
}
