import Foundation
import GRDB

/// What the user said about a Day's log, which decides whether it's a Logged day.
public enum DayMark: String, Hashable, Sendable {
    // Raw values are stored in the user database; never rename them.
    /// The Day's Log entries don't cover everything eaten, so it doesn't count toward
    /// Expenditure.
    case incomplete
    /// The Day has no Log entries on purpose (a fasting day), so it counts as zero intake.
    case complete
}

extension Logbook {
    /// Marks `day` incomplete or complete, or clears its mark with `nil`.
    public func markDay(_ day: Day, as mark: DayMark?) throws {
        try database.writer.write { db in
            _ = try DayMarkRow.filter(Column("day") == day.description).deleteAll(db)
            if let mark {
                try DayMarkRow(id: UUID(), day: day.description, mark: mark.rawValue).insert(db)
            }
        }
    }

    static func mark(on day: Day, in db: Database) throws -> DayMark? {
        try DayMarkRow
            .filter(Column("day") == day.description)
            .fetchOne(db)
            .flatMap { DayMark(rawValue: $0.mark) }
    }
}
