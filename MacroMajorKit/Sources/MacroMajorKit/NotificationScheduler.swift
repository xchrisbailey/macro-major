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

/// Whether the user lets the app post notifications.
public enum NotificationAuthorization: Hashable, Sendable {
    /// Never asked; turning on a reminder asks.
    case notDetermined
    /// Refused, either at the prompt or later in Settings. Only Settings can change it.
    case denied
    case authorized
}

/// One notification the scheduler should hold.
public struct ScheduledReminder: Hashable, Sendable {
    public var kind: ReminderKind
    public var trigger: Trigger

    public enum Trigger: Hashable, Sendable {
        /// Every day at this time.
        case daily(TimeOfDay)
        /// Once, on this Day at this time in the user's time zone.
        case once(Day, TimeOfDay)
    }

    public init(kind: ReminderKind, trigger: Trigger) {
        self.kind = kind
        self.trigger = trigger
    }

    /// Unique per kind, Day and time, so rescheduling can tell what's already pending
    /// without reading triggers back. Every identifier starts with ``identifierPrefix``.
    public var identifier: String {
        switch trigger {
        case .daily(let time): "\(Self.identifierPrefix)\(kind.rawValue).daily.\(time)"
        case .once(let day, let time): "\(Self.identifierPrefix)\(kind.rawValue).\(day).\(time)"
        }
    }

    /// Marks the app's reminders among everything it has pending.
    public static let identifierPrefix = "reminder."
}
