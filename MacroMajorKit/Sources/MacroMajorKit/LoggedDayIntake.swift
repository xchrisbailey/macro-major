import Foundation
import GRDB

/// Calories on each Logged day in a range, keyed by Day; Days that aren't Logged days are
/// left out.
enum LoggedDayIntake {
    static func fetch(from start: Day, through end: Day, in db: Database) throws -> [Day: Double] {
        let range = [start.description, end.description]
        let totals = try Row.fetchAll(
            db,
            sql: "SELECT day, SUM(calories) AS calories FROM logEntry WHERE day BETWEEN ? AND ? GROUP BY day",
            arguments: StatementArguments(range)
        )
        let marks = try DayMarkRow
            .filter(Column("day") >= start.description && Column("day") <= end.description)
            .fetchAll(db)
        var intake: [Day: Double] = [:]
        for row in totals {
            guard let day = Day(iso8601: row["day"]) else { continue }
            intake[day] = row["calories"]
        }
        for mark in marks {
            guard let day = Day(iso8601: mark.day) else { continue }
            switch DayMark(rawValue: mark.mark) {
            case .incomplete: intake[day] = nil
            case .complete: intake[day] = intake[day] ?? 0
            case nil: break
            }
        }
        return intake
    }
}
