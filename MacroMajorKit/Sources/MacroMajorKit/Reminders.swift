import Foundation
import GRDB
import OSLog

public enum ReminderError: Error, Hashable, Sendable {
    /// The user refused notifications, now or earlier in Settings.
    case notificationsDenied
}

/// The opt-in weigh-in and Check-in reminders: stores what the user chose and keeps the
/// system's pending notifications matching it.
///
/// The weigh-in reminder repeats daily. Check-in reminders are scheduled one per coming
/// Check-in Day, since that Day depends on setup, the Check-in weekday and the last answer,
/// which a repeating trigger can't follow; ``keepScheduled()`` moves them as those change.
public actor Reminders {
    /// Check-in reminders scheduled ahead. The app tops the list up whenever it runs.
    public static let checkInRemindersAhead = 4

    private let logbook: Logbook
    private let notifications: any NotificationScheduler

    public init(logbook: Logbook, notifications: some NotificationScheduler) {
        self.logbook = logbook
        self.notifications = notifications
    }

    /// Whether notifications are allowed, without asking.
    public func notificationAuthorization() async -> NotificationAuthorization {
        await notifications.authorizationStatus()
    }

    /// Asks for notification permission, then turns the reminder on. When notifications
    /// aren't allowed the reminder stays off and this throws
    /// ``ReminderError/notificationsDenied``; only the Settings app can change that.
    public func turnOn(_ kind: ReminderKind) async throws {
        guard try await notifications.requestAuthorization() else { throw ReminderError.notificationsDenied }
        try logbook.updateReminderSettings { $0[kind].isOn = true }
        try await reschedule()
    }

    public func turnOff(_ kind: ReminderKind) async throws {
        try logbook.updateReminderSettings { $0[kind].isOn = false }
        try await reschedule()
    }

    /// Moves the reminder to `time`, keeping it on or off.
    public func setTime(_ time: TimeOfDay, for kind: ReminderKind) async throws {
        try logbook.updateReminderSettings { $0[kind].time = time }
        try await reschedule()
    }

    /// Makes the pending notifications match the settings and the coming Check-in Days.
    /// Never asks for permission. The app calls it on launch and on each return to the
    /// app, so the Check-in reminders stay topped up as Days pass.
    public func reschedule() async throws {
        try await schedule(logbook.scheduledReminders())
    }

    /// Reschedules whenever the reminders, the Check-in weekday, setup or a Check-in answer
    /// change, until the task is cancelled.
    public func keepScheduled() async {
        do {
            for try await wanted in logbook.scheduledRemindersUpdates() {
                do {
                    try await schedule(wanted)
                } catch {
                    // Retried on the next change or the next `reschedule()`.
                    Self.logger.error("Scheduling reminders failed: \(error)")
                }
            }
        } catch {
            Self.logger.error("Watching for reminder changes stopped: \(error)")
        }
    }

    private static let logger = Logger(subsystem: "com.xchrisbailey.MacroMajor", category: "Reminders")

    /// Adds what's missing and removes what's no longer wanted, leaving the rest alone.
    private func schedule(_ wanted: [ScheduledReminder]) async throws {
        let pending = await notifications.pendingReminderIdentifiers()
        let wantedIdentifiers = Set(wanted.map(\.identifier))
        let stale = pending.filter { $0.hasPrefix(ScheduledReminder.identifierPrefix) && !wantedIdentifiers.contains($0) }
        if !stale.isEmpty {
            await notifications.removeReminders(withIdentifiers: stale.sorted())
        }
        for reminder in wanted where !pending.contains(reminder.identifier) {
            try await notifications.schedule(reminder)
        }
    }
}
