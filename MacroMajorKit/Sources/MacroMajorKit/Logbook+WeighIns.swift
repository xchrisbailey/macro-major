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
        guard weighIn.isValid else { throw WeighInError.invalidWeight }
        try database.writer.write { db in
            try WeighInRow(weighIn).insert(db)
        }
        return weighIn
    }

    /// Saves a changed weight or time. A new time can move the Weigh-in to another Day.
    @discardableResult
    public func updateWeighIn(_ weighIn: WeighIn) throws -> WeighIn {
        guard weighIn.isValid else { throw WeighInError.invalidWeight }
        var updated = weighIn
        updated.day = Day(weighIn.weighedAt, calendar: calendar)
        updated.weight = weighIn.weight.converted(to: .kilograms)
        try database.writer.write { db in
            do {
                try WeighInRow(updated).update(db)
            } catch RecordError.recordNotFound {
                throw WeighInError.notFound
            }
        }
        return updated
    }

    /// Deletes the Weigh-in; deleting one that's already gone does nothing.
    public func deleteWeighIn(id: WeighIn.ID) throws {
        try database.writer.write { db in
            _ = try WeighInRow.deleteOne(db, id: id)
        }
    }

    /// Every Weigh-in, with daily weights and the Trend weight through today.
    public func weightHistory() throws -> WeightHistory {
        let today = today
        return try database.writer.read { db in try Self.weightHistory(through: today, in: db, calendar: calendar) }
    }

    /// The weight history now, then again whenever a Weigh-in is logged, edited or deleted.
    public func weightHistoryUpdates(through today: Day) -> some AsyncSequence<WeightHistory, any Error> & Sendable {
        let calendar = calendar
        return ValueObservation
            .tracking { db in try Self.weightHistory(through: today, in: db, calendar: calendar) }
            .removeDuplicates()
            .values(in: database.writer)
    }

    static func weightHistory(through today: Day, in db: Database, calendar: Calendar) throws -> WeightHistory {
        let rows = try WeighInRow
            .order(Column("weighedAt"), Column.rowID)
            .fetchAll(db)
        return try WeightHistory(weighIns: rows.map { try $0.weighIn() }, through: today, calendar: calendar)
    }
}
