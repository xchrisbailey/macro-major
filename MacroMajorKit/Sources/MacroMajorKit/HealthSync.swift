import Foundation
import GRDB

/// Mirrors the log into Apple Health when the user has turned Health sync on: Log entries
/// and Weigh-ins entered in the app are written, and Weigh-ins from other apps are read in.
public actor HealthSync {
    private let logbook: Logbook
    private let store: any HealthStore

    public init(logbook: Logbook, store: some HealthStore) {
        self.logbook = logbook
        self.store = store
    }

    private var database: any DatabaseWriter { logbook.database.writer }

    /// Asks for Health access, then turns sync on.
    public func turnOn() async throws {
        try await store.requestAuthorization()
        try logbook.setHealthSyncOn(true)
    }

    /// Stops writing to and reading from Health. What's already there stays; changes made
    /// while sync is off are written when it's turned on again.
    public nonisolated func turnOff() throws {
        try logbook.setHealthSyncOn(false)
    }

    /// Writes every change Health hasn't seen yet. Does nothing while sync is off.
    ///
    /// A failed write stays pending for the next sync; the others still go through, and the
    /// first failure is rethrown at the end.
    public func sync() async throws {
        guard try logbook.isHealthSyncOn() else { return }
        let changes = try await database.read { db in try HealthChange.pending(in: db, calendar: self.logbook.calendar) }
        var firstError: (any Error)?
        for change in changes {
            do {
                try await write(change)
                try await database.write { db in try change.markWritten(in: db) }
            } catch {
                firstError = firstError ?? error
            }
        }
        if let firstError { throw firstError }
    }

    private func write(_ change: HealthChange) async throws {
        switch change.payload {
        case .food(let food): try await store.save(food)
        case .bodyMass(let bodyMass): try await store.save(bodyMass)
        case .deletedFood where change.row.writtenVersion > 0:
            try await store.deleteFood(syncIdentifier: change.row.id.uuidString.lowercased())
        case .deletedBodyMass where change.row.writtenVersion > 0:
            try await store.deleteBodyMass(syncIdentifier: change.row.id.uuidString.lowercased())
        case .deletedFood, .deletedBodyMass:
            // Never reached Health, so there's nothing to remove.
            break
        }
    }
}

/// One pending change and what to send Health for it.
private struct HealthChange: Sendable {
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

extension HealthFood {
    init(_ entry: LogEntry, version: Int, calendar: Calendar) {
        self.init(
            syncIdentifier: entry.id.uuidString.lowercased(),
            syncVersion: version,
            // English only in v1; the Kit has no string catalog.
            name: entry.name ?? "Quick add",
            date: entry.eatenAt(calendar: calendar),
            nutrition: entry.nutrition
        )
    }
}

extension HealthBodyMass {
    init(_ weighIn: WeighIn, version: Int) {
        self.init(
            syncIdentifier: weighIn.id.uuidString.lowercased(),
            syncVersion: version,
            date: weighIn.weighedAt,
            kilograms: weighIn.weight.converted(to: .kilograms).value
        )
    }
}

extension LogEntry {
    /// When Health should say this was eaten: the time it was logged when that's on its Day,
    /// otherwise a usual time for its Meal on that Day (it was logged for another Day, or
    /// moved there).
    func eatenAt(calendar: Calendar) -> Date {
        if Day(loggedAt, calendar: calendar) == day { return loggedAt }
        let (hour, minute) = switch meal {
        case .breakfast: (8, 0)
        case .lunch: (12, 30)
        case .snacks: (15, 30)
        case .dinner: (18, 30)
        }
        let start = day.startDate(in: calendar)
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: start) ?? start
    }
}

extension Logbook {
    /// Whether Health sync is on. It's off until the user turns it on.
    public func isHealthSyncOn() throws -> Bool {
        try database.writer.read { db in try Self.isHealthSyncOn(in: db) }
    }

    func setHealthSyncOn(_ isOn: Bool) throws {
        try database.writer.write { db in
            try SettingRow.save(isOn, forKey: SettingRow.healthSyncKey, in: db)
        }
    }

    static func isHealthSyncOn(in db: Database) throws -> Bool {
        try SettingRow.load(Bool.self, forKey: SettingRow.healthSyncKey, in: db) ?? false
    }
}
