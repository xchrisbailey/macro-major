import Foundation
import GRDB

extension Logbook {
    /// Records a body-weight reading taken at `date`, on the Day `date` falls on.
    @discardableResult
    public func logWeighIn(_ weight: Measurement<UnitMass>, at date: Date) throws -> WeighIn {
        let weighIn = WeighIn(
            id: UUID(),
            day: Day(date, calendar: calendar),
            weighedAt: date,
            weight: weight.converted(to: .kilograms)
        )
        try database.writer.write { db in
            try WeighInRow(weighIn).insert(db)
        }
        return weighIn
    }

    public func weightHistory() throws -> WeightHistory {
        try database.writer.read { db in try Self.weightHistory(through: today, in: db, calendar: calendar) }
    }

    static func weightHistory(through today: Day, in db: Database, calendar: Calendar) throws -> WeightHistory {
        let rows = try WeighInRow
            .order(Column("weighedAt"), Column.rowID)
            .fetchAll(db)
        return try WeightHistory(weighIns: rows.map { try $0.weighIn() }, through: today, calendar: calendar)
    }
}
