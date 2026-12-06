import Foundation
import UserNotifications

/// Pure date-evaluation helper for "Letter to Future Self" time-capsule letters.
enum FutureLetterState: Equatable, Sendable {
    case unlocked
    case sealedUntil(Date)

    static func evaluate(unlockAt: Date?, now: Date = Date()) -> FutureLetterState {
        guard let unlockAt, unlockAt > now else {
            return .unlocked
        }
        return .sealedUntil(unlockAt)
    }

    var isTimeLocked: Bool {
        if case .sealedUntil = self { return true }
        return false
    }
}

/// Schedules and cancels strictly local `UserNotifications` reminders for sealed time-capsule letters.
/// Zero remote push servers; notifications live entirely on the user's device.
@MainActor
enum FutureLetterNotificationService {
    static func notificationIdentifier(for documentID: UUID) -> String {
        "retro.future_letter.\(documentID.uuidString)"
    }

    static func scheduleUnlockReminder(
        documentID: UUID,
        title: String,
        unlockDate: Date
    ) async -> Bool {
        let center = UNUserNotificationCenter.current()
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound])
            guard granted else { return false }

            let content = UNMutableNotificationContent()
            content.title = String(localized: "future_letter.notification.title")
            let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmedTitle.isEmpty {
                content.body = String(localized: "future_letter.notification.body_generic")
            } else {
                content.body = String(localized: "future_letter.notification.body_named \(trimmedTitle)")
            }
            content.sound = .default

            var comps = Calendar.current.dateComponents([.year, .month, .day], from: unlockDate)
            comps.hour = 9
            comps.minute = 0

            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let request = UNNotificationRequest(
                identifier: notificationIdentifier(for: documentID),
                content: content,
                trigger: trigger
            )
            try await center.add(request)
            return true
        } catch {
            return false
        }
    }

    static func cancelReminder(for documentID: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: [notificationIdentifier(for: documentID)]
        )
    }
}
