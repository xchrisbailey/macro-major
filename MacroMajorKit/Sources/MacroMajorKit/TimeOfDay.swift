import Foundation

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
        "\(hour.formatted(Self.part)):\(minute.formatted(Self.part))"
    }

    /// ASCII digits whatever the user's locale, because the stored reminder identifiers are
    /// built from this. Zero-padded like the `%02d` it replaces.
    private static let part = IntegerFormatStyle<Int>.number
        .precision(.integerLength(2...))
        .grouping(.never)
        .locale(Locale(identifier: "en_US_POSIX"))

    public static func < (lhs: TimeOfDay, rhs: TimeOfDay) -> Bool {
        (lhs.hour, lhs.minute) < (rhs.hour, rhs.minute)
    }
}
