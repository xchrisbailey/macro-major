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
/// Both reminders are scheduled one per Day rather than as a repeating trigger, which
/// couldn't follow the data: the weigh-in reminder skips Days that already have a Weigh-in,
/// and the Check-in Day depends on setup, the Check-in weekday and the last answer.
/// ``keepScheduled()`` moves them as those change, and the app tops them up whenever it runs.
public actor Reminders {
    /// Check-in reminders scheduled ahead.
    public static let checkInRemindersAhead = 4

    /// Days, from today, that get a weigh-in reminder. Long enough to keep reminding through
    /// a month away from the app, and with ``checkInRemindersAhead`` well inside the 64
    /// notifications iOS keeps pending per app (it drops the rest silently).
    public static let weighInDaysAhead = 30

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
    /// ``ReminderError/notificationsDenied``; only the Settings app can change that. It also
    /// stays off when the system won't take its notifications, so the setting never claims a
    /// reminder that can't arrive.
    public func turnOn(_ kind: ReminderKind) async throws {
        guard try await notifications.requestAuthorization() else { throw ReminderError.notificationsDenied }
        try logbook.updateReminderSettings { $0[kind].isOn = true }
        do {
            try await reschedule()
        } catch {
            try logbook.updateReminderSettings { $0[kind].isOn = false }
            try? await reschedule()
            throw error
        }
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
        // One pass at a time: the actor lets calls interleave at each await, so a settings
        // change and the observer would otherwise both add the same notification. Each pass
        // reads the settings when it starts, so a queued pass never applies stale ones.
        let previous = lastPass
        let pass = Task {
            _ = await previous?.result
            try await self.applyScheduledReminders()
        }
        lastPass = pass
        try await pass.value
    }

    private var lastPass: Task<Void, any Error>?

    /// Reschedules whenever the reminders, the Check-in weekday, setup or a Check-in answer
    /// change, until the task is cancelled.
    public func keepScheduled() async {
        do {
            for try await _ in logbook.scheduledRemindersUpdates() {
                do {
                    try await reschedule()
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
    private func applyScheduledReminders() async throws {
        let wanted = try logbook.scheduledReminders()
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
