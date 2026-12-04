import Foundation
import GRDB

/// When Check-ins fall, without the data they look at: cheap enough to work out on every
/// change to the log, as reminders do.
struct CheckInSchedule {
    /// Setup's Day, or without setup the first Log entry's.
    let startDay: Day
    /// `nil` until setup or a Check-in has estimated one.
    let previousExpenditure: Double?
    /// 1 = Sunday … 7 = Saturday.
    let weekday: Int
    let last: CheckInRecord?

    enum Timing: Equatable {
        /// A Check-in is due for this Day (today or the latest one missed).
        case due(Day)
        /// None is due; the next falls on this Day.
        case upcoming(Day)
    }

    /// `nil` before setup and the first Log entry.
    static func fetch(in db: Database, calendar: Calendar) throws -> CheckInSchedule? {
        guard let startDay = try Logbook.checkInStartDay(in: db),
              let weekday = try Logbook.checkInWeekday(in: db, calendar: calendar)
        else { return nil }
        let previousExpenditure = try SettingRow.load(Double.self, forKey: SettingRow.expenditureKey, in: db)
        let last = try CheckInRow.order(Column("day").desc).fetchOne(db)?.record()
        return CheckInSchedule(startDay: startDay, previousExpenditure: previousExpenditure, weekday: weekday, last: last)
    }

    func timing(today: Day, calendar: Calendar) -> Timing {
        var earliest = startDay.adding(days: CheckIn.firstCheckInWait, calendar: calendar)
        if let last {
            earliest = max(earliest, last.day.adding(days: 7, calendar: calendar))
        }
        // The latest chosen weekday that's due, so a missed Check-in waits for the next launch
        // and several missed weeks become one.
        let latestWeekday = today.adding(days: -((today.weekday(in: calendar) - weekday + 7) % 7), calendar: calendar)
        if latestWeekday >= earliest {
            return .due(latestWeekday)
        }
        return .upcoming(nextWeekday(onOrAfter: earliest, calendar: calendar))
    }

    func nextWeekday(onOrAfter day: Day, calendar: Calendar) -> Day {
        day.adding(days: (weekday - day.weekday(in: calendar) + 7) % 7, calendar: calendar)
    }
}
