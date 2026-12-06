import AVFoundation
import XCTest
@testable import RetroTypewriter

@MainActor
final class Phase6CommercialAndRitualsTests: XCTestCase {
    func testCollectorEditionManifestsAndProEntitlementGating() async {
        let catalog = ThemeCatalog(bundle: .main)

        // 3 Free MVP + 2 Pro Collector Edition typewriters = 5 total
        XCTAssertEqual(catalog.typewriters.count, 5)
        XCTAssertEqual(catalog.typewriters.filter(\.isFree).count, 3)
        XCTAssertEqual(catalog.typewriters.filter(\.isPro).count, 2)

        // 6 Free MVP + 2 Pro Collector Edition papers = 8 total
        XCTAssertEqual(catalog.papers.count, 8)
        XCTAssertEqual(catalog.papers.filter(\.isFree).count, 6)
        XCTAssertEqual(catalog.papers.filter(\.isPro).count, 2)

        let entitlement = FreeMVPStoreEntitlementService(status: .mvpFree)
        let burgundy = catalog.typewriter(id: "tw_burgundy_velvet")
        let rosePaper = catalog.paper(id: "paper_rose_blush")
        let classicBlack = catalog.typewriter(id: "tw_classic_black")

        XCTAssertTrue(entitlement.canUseAsset(classicBlack))
        XCTAssertFalse(entitlement.canUseAsset(burgundy))
        XCTAssertFalse(entitlement.canUseAsset(rosePaper))

        // Hard product invariant: existing user documents are NEVER locked even when on free tier
        let userJournal = Document(documentType: .journal, bodyText: "My private journal entry.")
        XCTAssertTrue(entitlement.canEditExistingDocument(userJournal))

        // Unlocking Pro grants access to Collector Edition machines and papers
        let outcome = await entitlement.purchasePro()
        XCTAssertEqual(outcome, .purchased)
        XCTAssertEqual(entitlement.status.tier, .pro)
        XCTAssertTrue(entitlement.canUseAsset(burgundy))
        XCTAssertTrue(entitlement.canUseAsset(rosePaper))
    }

    func testFutureLetterTimeCapsuleStateEvaluation() {
        let now = Date(timeIntervalSince1970: 1_760_000_000)
        let futureDate = now.addingTimeInterval(86_400 * 10)
        let pastDate = now.addingTimeInterval(-3600)

        XCTAssertEqual(FutureLetterState.evaluate(unlockAt: nil, now: now), .unlocked)
        XCTAssertEqual(FutureLetterState.evaluate(unlockAt: pastDate, now: now), .unlocked)
        XCTAssertFalse(FutureLetterState.evaluate(unlockAt: pastDate, now: now).isTimeLocked)

        let sealed = FutureLetterState.evaluate(unlockAt: futureDate, now: now)
        XCTAssertEqual(sealed, .sealedUntil(futureDate))
        XCTAssertTrue(sealed.isTimeLocked)

        let id = UUID()
        XCTAssertEqual(
            FutureLetterNotificationService.notificationIdentifier(for: id),
            "retro.future_letter.\(id.uuidString)"
        )
    }

    func testAmbientSoundEngineSynthesizesCleanBoundedLoopBuffers() throws {
        let format = try XCTUnwrap(
            AVAudioFormat(standardFormatWithSampleRate: AmbientSoundEngine.sampleRate, channels: 1)
        )

        for scape in [AmbientSoundscape.rain, .fireplace, .cafe] {
            let buffer = AmbientSoundEngine.synthesizeLoopBuffer(for: scape, format: format, durationSeconds: 1.0)
            XCTAssertGreaterThan(buffer.frameLength, 40_000)
            let samples = try XCTUnwrap(buffer.floatChannelData?[0])
            var maxAbs: Float = 0
            for idx in 0..<Int(buffer.frameLength) {
                let s = samples[idx]
                XCTAssertFalse(s.isNaN, "NaN sample found in \(scape)")
                XCTAssertFalse(s.isInfinite, "Infinite sample found in \(scape)")
                maxAbs = max(maxAbs, abs(s))
            }
            XCTAssertGreaterThan(maxAbs, 0.01, "\(scape) buffer should produce audible signal")
            XCTAssertLessThanOrEqual(maxAbs, 0.90, "\(scape) buffer must stay cleanly headroom-bounded")
        }
    }

    func testAppLockServiceStateTransitionsAndPersistence() throws {
        let suiteName = "retro.test.applock.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let service = AppLockService(userDefaults: defaults)
        XCTAssertFalse(service.isLockEnabled)
        XCTAssertFalse(service.isLocked)

        service.setLockEnabled(true)
        XCTAssertTrue(service.isLockEnabled)
        service.lockIfEnabled()
        XCTAssertTrue(service.isLocked)

        // Fresh instance reads persisted preference and starts locked
        let reloaded = AppLockService(userDefaults: defaults)
        XCTAssertTrue(reloaded.isLockEnabled)
        XCTAssertTrue(reloaded.isLocked)

        reloaded.setLockEnabled(false)
        XCTAssertFalse(reloaded.isLockEnabled)
        XCTAssertFalse(reloaded.isLocked)
    }

    func testCloudSyncServiceDefaultsToLocalFirstOptIn() throws {
        let suiteName = "retro.test.cloudsync.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let sync = CloudSyncService(userDefaults: defaults)
        XCTAssertFalse(sync.isSyncOptedIn)

        sync.isSyncOptedIn = true
        let reloaded = CloudSyncService(userDefaults: defaults)
        XCTAssertTrue(reloaded.isSyncOptedIn)
    }
}
