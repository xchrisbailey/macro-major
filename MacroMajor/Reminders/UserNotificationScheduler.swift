import Foundation
import MacroMajorKit
import OSLog
import UserNotifications

/// Local notifications through UserNotifications: the app's side of `NotificationScheduler`.
nonisolated struct UserNotificationScheduler: NotificationScheduler {
    private var center: UNUserNotificationCenter { .current() }

    func authorizationStatus() async -> NotificationAuthorization {
        switch await center.notificationSettings().authorizationStatus {
        case .notDetermined: .notDetermined
        case .authorized, .provisional, .ephemeral: .authorized
        case .denied: .denied
        @unknown default: .denied
        }
    }

    /// The system shows its prompt only the first time; after that this returns the
    /// earlier answer, or what the user has since chosen in Settings.
    func requestAuthorization() async throws -> Bool {
        try await center.requestAuthorization(options: [.alert, .sound])
    }

    func pendingReminderIdentifiers() async -> Set<String> {
        Set(await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(ScheduledReminder.identifierPrefix) })
    }

    func schedule(_ reminder: ScheduledReminder) async throws {
        let content = UNMutableNotificationContent()
        content.title = reminder.kind.notificationTitle
        content.body = reminder.kind.notificationBody
        content.sound = .default
        content.threadIdentifier = reminder.kind.rawValue

        // Components without a time zone fire at that wall-clock time wherever the user is.
        let trigger = switch reminder.trigger {
        case .daily(let time):
            UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: time.hour, minute: time.minute), repeats: true)
        case .once(let day, let time):
            UNCalendarNotificationTrigger(
                dateMatching: DateComponents(year: day.year, month: day.month, day: day.day, hour: time.hour, minute: time.minute),
                repeats: false
            )
        }
        do {
            try await center.add(UNNotificationRequest(identifier: reminder.identifier, content: content, trigger: trigger))
        } catch let error as NSError where Self.meansNotAllowed(error) {
            throw ReminderError.notificationsDenied
        }
        Logger.reminders.info("Scheduled \(reminder.identifier, privacy: .public)")
    }

    /// The system refusing the app's notifications. iOS 27 reports it as code 2003 ("Source
    /// is not authorized"), which has no `UNError.Code` case.
    private static func meansNotAllowed(_ error: NSError) -> Bool {
        error.domain == UNErrorDomain && [UNError.Code.notificationsNotAllowed.rawValue, 2003].contains(error.code)
    }

    func removeReminders(withIdentifiers identifiers: [String]) async {
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
        Logger.reminders.info("Removed \(identifiers.joined(separator: ", "), privacy: .public)")
    }
}
