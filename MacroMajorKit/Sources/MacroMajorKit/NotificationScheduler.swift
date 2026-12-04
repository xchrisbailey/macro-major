import Foundation

/// The edge between reminders and the system's notification center. The app implements it
/// with UserNotifications; tests use a fake. Kept free of UserNotifications types so the Kit
/// builds and tests on macOS without touching real notifications.
public protocol NotificationScheduler: Sendable {
    func authorizationStatus() async -> NotificationAuthorization

    /// Shows the system's permission prompt if the user hasn't answered it yet, and returns
    /// whether notifications are allowed.
    func requestAuthorization() async throws -> Bool

    /// Identifiers of the reminders this app has scheduled that haven't fired for good yet.
    func pendingReminderIdentifiers() async -> Set<String>

    /// Schedules `reminder`, replacing a pending one with the same identifier.
    func schedule(_ reminder: ScheduledReminder) async throws

    func removeReminders(withIdentifiers identifiers: [String]) async
}
