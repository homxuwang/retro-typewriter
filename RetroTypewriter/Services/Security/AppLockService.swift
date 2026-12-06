import Foundation
import LocalAuthentication
import Observation

/// Manages optional Face ID / Touch ID / device passcode app-access lock.
/// Security boundary: protects on-device UI access when returning to the app;
/// relies on iOS Data Protection for at-rest sandbox encryption rather than custom crypto.
@MainActor
@Observable
final class AppLockService {
    private static let enabledKey = "retro.security.appLockEnabled"

    private(set) var isLockEnabled: Bool
    private(set) var isLocked: Bool = false
    private(set) var lastAuthError: String?

    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        let saved = userDefaults.bool(forKey: Self.enabledKey)
        self.isLockEnabled = saved
        self.isLocked = saved
    }

    var biometricSymbolName: String {
        let context = LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        switch context.biometryType {
        case .faceID: return "faceid"
        case .touchID: return "touchid"
        case .opticID: return "opticid"
        case .none: return "lock.fill"
        @unknown default: return "lock.fill"
        }
    }

    var canUseDeviceAuthentication: Bool {
        let context = LAContext()
        return context.canEvaluatePolicy(.deviceOwnerAuthentication, error: nil)
    }

    func setLockEnabled(_ enabled: Bool) {
        isLockEnabled = enabled
        userDefaults.set(enabled, forKey: Self.enabledKey)
        if !enabled {
            isLocked = false
            lastAuthError = nil
        }
    }

    func lockIfEnabled() {
        guard isLockEnabled else { return }
        isLocked = true
        lastAuthError = nil
    }

    func unlockWithBiometricsOrPasscode() async -> Bool {
        guard isLockEnabled else {
            isLocked = false
            return true
        }

        let context = LAContext()
        var evalError: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &evalError) else {
            // Gracefully unlock if device has no passcode/biometrics configured so user is never trapped.
            isLocked = false
            lastAuthError = nil
            return true
        }

        let reason = String(localized: "applock.reason")
        do {
            let success = try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
            if success {
                isLocked = false
                lastAuthError = nil
            }
            return success
        } catch {
            lastAuthError = error.localizedDescription
            return false
        }
    }
}
