import Foundation

/// One notification the scheduler should hold.
public struct ScheduledReminder: Hashable, Sendable {
    public var kind: ReminderKind
    public var trigger: Trigger

    public enum Trigger: Hashable, Sendable {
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
        case .once(let day, let time): "\(Self.identifierPrefix)\(kind.rawValue).\(day).\(time)"
        }
    }

    /// Marks the app's reminders among everything it has pending.
    public static let identifierPrefix = "reminder."
}
