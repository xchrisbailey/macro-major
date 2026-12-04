import Foundation
import GRDB
import OSLog

/// One pending change and what to send Health for it.
struct HealthChange: Sendable {
    enum Payload: Sendable {
        case food(HealthFood)
        case deletedFood
        case bodyMass(HealthBodyMass)
        case deletedBodyMass
    }

    var row: HealthSyncRow
    var payload: Payload

    static func pending(in db: Database, calendar: Calendar) throws -> [HealthChange] {
        try HealthSyncRow.pending(in: db).compactMap { row in
            switch (row.kind, row.isDeleted) {
            case (HealthSyncRow.logEntryKind, true):
                return HealthChange(row: row, payload: .deletedFood)
            case (HealthSyncRow.logEntryKind, false):
                guard let entry = try LogEntryRow.fetchOne(db, sql: source("logEntry"), arguments: [row.rowID])?.logEntry() else {
                    return nil
                }
                return HealthChange(row: row, payload: .food(HealthFood(entry, version: row.version, calendar: calendar)))
            case (HealthSyncRow.weighInKind, true):
                return HealthChange(row: row, payload: .deletedBodyMass)
            case (HealthSyncRow.weighInKind, false):
                guard let weighIn = try WeighInRow.fetchOne(db, sql: source("weighIn"), arguments: [row.rowID])?.weighIn() else {
                    return nil
                }
                return HealthChange(row: row, payload: .bodyMass(HealthBodyMass(weighIn, version: row.version)))
            default:
                return nil
            }
        }
    }

    /// The source row for a `healthSync` row, by its rowid.
    private static func source(_ table: String) -> String {
        "SELECT \(table).* FROM \(table) JOIN healthSync ON healthSync.id = \(table).id WHERE healthSync.rowid = ?"
    }

    /// Records that Health now has this version. A change made while the write was in
    /// flight raised the version again, so it stays pending.
    func markWritten(in db: Database) throws {
        if row.isDeleted {
            try db.execute(sql: "DELETE FROM healthSync WHERE rowid = ? AND version = ?", arguments: [row.rowID, row.version])
        } else {
            try db.execute(
                sql: "UPDATE healthSync SET writtenVersion = ? WHERE rowid = ? AND writtenVersion < ?",
                arguments: [row.version, row.rowID, row.version]
            )
        }
    }
}
