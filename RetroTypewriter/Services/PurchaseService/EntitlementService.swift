import Foundation
import Observation
import StoreKit

/// Subscription/entitlement tiers for Retro Typewriter.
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

    static let lifetimePro = EntitlementStatus(
        tier: .pro,
        unlockedPackIDs: [StoreProductID.proLifetime],
        lastVerifiedAt: Date()
    )
}

enum StoreProductID {
    static let proLifetime = "com.homxuwang.retrotypewriter.pro.lifetime"
    static let allProductIDs: [String] = [proLifetime]
}

enum PurchaseOutcome: Equatable, Sendable {
    case purchased
    case pending
    case cancelled
    case unverified
}

/// Clean StoreKit 2 entitlement boundary decoupled from UI views and editors.
/// Product guarantee: existing user journals, letters, and postcards are NEVER paywalled.
@MainActor
protocol EntitlementServiceProtocol: AnyObject, Sendable {
    var status: EntitlementStatus { get }
    var proProductDisplayPrice: String { get }
    var isPurchasing: Bool { get }
    var lastErrorMessage: String? { get }

    func canUseAsset(_ descriptor: any AssetDescriptorProtocol) -> Bool
    func canEditExistingDocument(_ document: Document) -> Bool
    func loadProducts() async
    func purchasePro() async -> PurchaseOutcome
    func refreshEntitlements() async
    func restorePurchases() async throws
}

/// Offline / test implementation where all free items are unlocked (or Pro can be simulated in unit tests).
@MainActor
@Observable
final class FreeMVPStoreEntitlementService: EntitlementServiceProtocol {
    private(set) var status: EntitlementStatus
    let proProductDisplayPrice: String = "$7.99"
    let isPurchasing: Bool = false
    let lastErrorMessage: String? = nil

    init(status: EntitlementStatus = .mvpFree) {
        self.status = status
    }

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

    func loadProducts() async {}

    func purchasePro() async -> PurchaseOutcome {
        status = .lifetimePro
        return .purchased
    }

    func refreshEntitlements() async {}

    func restorePurchases() async throws {}
}

/// Production StoreKit 2 one-time lifetime Pro entitlement manager.
/// Observes `Transaction.updates` for seamless family sharing, Ask-to-Buy, and refund revocations.
@MainActor
@Observable
final class StoreKit2EntitlementService: EntitlementServiceProtocol {
    private(set) var status: EntitlementStatus = .mvpFree
    private(set) var proProduct: Product?
    private(set) var isPurchasing: Bool = false
    private(set) var lastErrorMessage: String?

    private var updatesTask: Task<Void, Never>?

    var proProductDisplayPrice: String {
        proProduct?.displayPrice ?? "$7.99"
    }

    init(startListening: Bool = true) {
        if startListening {
            updatesTask = Task { @MainActor [weak self] in
                await self?.refreshEntitlements()
                await self?.loadProducts()
                await self?.observeTransactionUpdates()
            }
        }
    }

    func canUseAsset(_ descriptor: any AssetDescriptorProtocol) -> Bool {
        if descriptor.isFree || !descriptor.isPro {
            return true
        }
        return status.tier == .pro || status.unlockedPackIDs.contains(descriptor.id)
    }

    func canEditExistingDocument(_ document: Document) -> Bool {
        // Hard product invariant: user's own created journals, letters, and postcards are NEVER locked.
        true
    }

    func loadProducts() async {
        do {
            let products = try await Product.products(for: StoreProductID.allProductIDs)
            proProduct = products.first(where: { $0.id == StoreProductID.proLifetime })
        } catch {
            // Silently keep fallback display price when offline; StoreKit will retry on next sheet open.
        }
    }

    func purchasePro() async -> PurchaseOutcome {
        lastErrorMessage = nil
        if proProduct == nil {
            await loadProducts()
        }
        guard let product = proProduct else {
            lastErrorMessage = String(localized: "pro.error.unavailable")
            return .cancelled
        }

        isPurchasing = true
        defer { isPurchasing = false }

        do {
            let result = try await product.purchase()
            switch result {
            case let .success(verification):
                switch verification {
                case let .verified(transaction):
                    await transaction.finish()
                    await refreshEntitlements()
                    return .purchased
                case .unverified:
                    lastErrorMessage = String(localized: "pro.error.unverified")
                    return .unverified
                }
            case .pending:
                return .pending
            case .userCancelled:
                return .cancelled
            @unknown default:
                return .cancelled
            }
        } catch {
            lastErrorMessage = error.localizedDescription
            return .cancelled
        }
    }

    func refreshEntitlements() async {
        var unlocked: Set<String> = []
        var hasPro = false

        for await result in Transaction.currentEntitlements {
            guard case let .verified(transaction) = result else { continue }
            guard transaction.revocationDate == nil else { continue }
            unlocked.insert(transaction.productID)
            if transaction.productID == StoreProductID.proLifetime {
                hasPro = true
            }
        }

        status = EntitlementStatus(
            tier: hasPro ? .pro : .free,
            unlockedPackIDs: unlocked,
            lastVerifiedAt: Date()
        )
    }

    func restorePurchases() async throws {
        lastErrorMessage = nil
        try await AppStore.sync()
        await refreshEntitlements()
    }

    private func observeTransactionUpdates() async {
        for await update in Transaction.updates {
            guard case let .verified(transaction) = update else { continue }
            await transaction.finish()
            await refreshEntitlements()
        }
    }
}
