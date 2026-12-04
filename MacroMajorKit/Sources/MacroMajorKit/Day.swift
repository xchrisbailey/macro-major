import Foundation

/// One calendar date in the user's local time. The log and Targets are counted in Days.
public struct Day: Hashable, Comparable, Sendable {
    public let year: Int
    public let month: Int
    public let day: Int

    public init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    /// The Day `date` falls on in `calendar`'s time zone.
    public init(_ date: Date, calendar: Calendar) {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(year: parts.year ?? 0, month: parts.month ?? 0, day: parts.day ?? 0)
    }

    /// The start of this Day in `calendar`'s time zone.
    public func startDate(in calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day)) ?? .distantPast
    }

    public func adding(days: Int, calendar: Calendar) -> Day {
        let start = startDate(in: calendar)
        return Day(calendar.date(byAdding: .day, value: days, to: start) ?? start, calendar: calendar)
    }

    public static func < (lhs: Day, rhs: Day) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }
}

extension Day: CustomStringConvertible {
    /// ISO 8601 date, such as `2026-12-01`. Also the stored form, so text order is date order.
    public var description: String {
        "\(year.formatted(Self.yearPart))-\(month.formatted(Self.monthOrDayPart))-\(day.formatted(Self.monthOrDayPart))"
    }

    /// ASCII digits and hyphens whatever the user's locale, because the stored form is
    /// compared as text. Zero-padded like the `%04d`/`%02d` it replaces.
    private static let yearPart = IntegerFormatStyle<Int>.number
        .precision(.integerLength(4...))
        .grouping(.never)
        .locale(Locale(identifier: "en_US_POSIX"))
    private static let monthOrDayPart = IntegerFormatStyle<Int>.number
        .precision(.integerLength(2...))
        .grouping(.never)
        .locale(Locale(identifier: "en_US_POSIX"))

    init?(iso8601 text: String) {
        let parts = text.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        self.init(year: parts[0], month: parts[1], day: parts[2])
    }
}
