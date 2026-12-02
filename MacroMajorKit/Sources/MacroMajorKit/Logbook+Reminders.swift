import Foundation
import GRDB

extension Logbook {
    /// The weigh-in and Check-in reminders as the user left them; both off by default.
    public func reminderSettings() throws -> ReminderSettings {
        try database.writer.read { db in try Self.reminderSettings(in: db) }
    }

    /// The reminder settings now, then again whenever they change.
    public func reminderSettingsUpdates() -> some AsyncSequence<ReminderSettings, any Error> & Sendable {
        ValueObservation
            .tracking { db in try Self.reminderSettings(in: db) }
            .removeDuplicates()
            .values(in: database.writer)
    }

    static func reminderSettings(in db: Database) throws -> ReminderSettings {
        try SettingRow.load(ReminderSettings.self, forKey: SettingRow.remindersKey, in: db) ?? .default
    }

    /// The notifications that should be pending now.
    func scheduledReminders() throws -> [ScheduledReminder] {
        let now = now()
        let calendar = calendar
        return try database.writer.read { db in try Self.scheduledReminders(now: now, in: db, calendar: calendar) }
    }

    /// The notifications that should be pending, again whenever they change.
    func scheduledRemindersUpdates() -> some AsyncSequence<[ScheduledReminder], any Error> & Sendable {
        let now = now
        let calendar = calendar
        return ValueObservation
            .tracking { db in try Self.scheduledReminders(now: now(), in: db, calendar: calendar) }
            .removeDuplicates()
            .values(in: database.writer)
    }

    static func scheduledReminders(now: Date, in db: Database, calendar: Calendar) throws -> [ScheduledReminder] {
        let settings = try reminderSettings(in: db)
        var wanted: [ScheduledReminder] = []
        let today = Day(now, calendar: calendar)
        // Only read when the reminder is on, so the observation doesn't track Weigh-ins (or,
        // below, the Check-in tables) for nothing.
        if settings.weighIn.isOn {
            let time = settings.weighIn.time
            let last = today.adding(days: Reminders.weighInDaysAhead - 1, calendar: calendar)
            // Imported Health readings are rows here too, so they count.
            let weighedDays = try Set(
                String.fetchAll(
                    db,
                    WeighInRow.select(Column("day"), as: String.self)
                        .filter(Column("day") >= today.description && Column("day") <= last.description)
                )
            )
            wanted += (0..<Reminders.weighInDaysAhead)
                .map { today.adding(days: $0, calendar: calendar) }
                .filter { !weighedDays.contains($0.description) && time.date(on: $0, in: calendar) > now }
                .map { ScheduledReminder(kind: .weighIn, trigger: .once($0, time)) }
        }
        if settings.checkIn.isOn, let schedule = try CheckInSchedule.fetch(in: db, calendar: calendar) {
            let time = settings.checkIn.time
            let next = switch schedule.timing(today: today, calendar: calendar) {
            // Unanswered, it's due again on each Check-in weekday from today on.
            case .due: schedule.nextWeekday(onOrAfter: today, calendar: calendar)
            case .upcoming(let day): day
            }
            // One spare, in case the first one's time has already passed today.
            wanted += (0...Reminders.checkInRemindersAhead)
                .map { next.adding(days: 7 * $0, calendar: calendar) }
                .filter { time.date(on: $0, in: calendar) > now }
                .prefix(Reminders.checkInRemindersAhead)
                .map { ScheduledReminder(kind: .checkIn, trigger: .once($0, time)) }
        }
        return wanted
    }

    /// Changes the stored reminder settings in one write, so two windows editing different
    /// reminders don't undo each other.
    func updateReminderSettings(_ change: @Sendable (inout ReminderSettings) -> Void) throws {
        try database.writer.write { db in
            var settings = try Self.reminderSettings(in: db)
            change(&settings)
            try SettingRow.save(settings, forKey: SettingRow.remindersKey, in: db)
        }
    }
}
