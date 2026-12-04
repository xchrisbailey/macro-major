import Foundation

/// What a reminder nudges the user to do.
public enum ReminderKind: String, CaseIterable, Hashable, Sendable {
    /// Each Day at the chosen time, unless that Day already has a Weigh-in.
    case weighIn
    /// On the Check-in weekday, at the chosen time, when a Check-in is due that Day.
    case checkIn
}

/// A wall-clock time in the user's time zone, to the minute.
public struct TimeOfDay: Hashable, Comparable, Sendable, Codable, CustomStringConvertible {
    public let hour: Int
    public let minute: Int

    /// Clamps to 00:00–23:59.
    public init(hour: Int, minute: Int) {
        self.hour = min(max(hour, 0), 23)
        self.minute = min(max(minute, 0), 59)
    }

    /// The time `date` shows in `calendar`'s time zone.
    public init(_ date: Date, calendar: Calendar) {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        self.init(hour: parts.hour ?? 0, minute: parts.minute ?? 0)
    }

    /// This time on `day` in `calendar`'s time zone.
    public func date(on day: Day, in calendar: Calendar) -> Date {
        calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day.startDate(in: calendar))
            ?? day.startDate(in: calendar)
    }

    /// `HH:MM`, 24-hour. Also part of the stored reminder identifiers.
    public var description: String {
        String(format: "%02d:%02d", hour, minute)
    }

    public static func < (lhs: TimeOfDay, rhs: TimeOfDay) -> Bool {
        (lhs.hour, lhs.minute) < (rhs.hour, rhs.minute)
    }
}

/// One reminder the user can opt in to. Its time is kept while it's off, so turning it
/// back on picks up where the user left it.
public struct Reminder: Hashable, Sendable, Codable {
    public var isOn: Bool
    public var time: TimeOfDay

    public init(isOn: Bool, time: TimeOfDay) {
        self.isOn = isOn
        self.time = time
    }
}

/// Both reminders. Off until the user turns them on.
public struct ReminderSettings: Hashable, Sendable, Codable {
    public var weighIn: Reminder
    public var checkIn: Reminder

    public init(weighIn: Reminder, checkIn: Reminder) {
        self.weighIn = weighIn
        self.checkIn = checkIn
    }

    public static let `default` = ReminderSettings(
        weighIn: Reminder(isOn: false, time: TimeOfDay(hour: 7, minute: 0)),
        checkIn: Reminder(isOn: false, time: TimeOfDay(hour: 9, minute: 0))
    )

    public subscript(kind: ReminderKind) -> Reminder {
        get {
            switch kind {
            case .weighIn: weighIn
            case .checkIn: checkIn
            }
        }
        set {
            switch kind {
            case .weighIn: weighIn = newValue
            case .checkIn: checkIn = newValue
            }
        }
    }
}
