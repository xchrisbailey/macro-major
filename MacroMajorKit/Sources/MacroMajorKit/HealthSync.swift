import Foundation
import GRDB
import OSLog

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
    ///
    /// Health's body-mass history is read again from the start, since readings deleted in
    /// Health while sync was off may no longer be reported as deletions.
    public func turnOn() async throws {
        try await store.requestAuthorization()
        try await database.write { db in
            try SettingRow.deleteOne(db, key: SettingRow.healthBodyMassAnchorKey)
            try SettingRow.save(true, forKey: SettingRow.healthSyncKey, in: db)
        }
    }

    /// Stops writing to and reading from Health. What's already there stays; changes made
    /// while sync is off are written when it's turned on again.
    public nonisolated func turnOff() throws {
        try logbook.setHealthSyncOn(false)
    }

    /// Writes every change Health hasn't seen yet, then reads in Weigh-ins other apps added
    /// or deleted. Does nothing while sync is off.
    public func sync() async throws {
        var firstError: (any Error)?
        do { try await writePendingChanges() } catch { firstError = error }
        do { try await readWeighIns() } catch { firstError = firstError ?? error }
        if let firstError { throw firstError }
    }

    /// Writes pending changes whenever the log changes, until the task is cancelled. Reading
    /// Weigh-ins is left to `sync()`, which the app calls on launch and when it comes back
    /// to the foreground.
    public func writeChangesAsTheyHappen() async {
        let pending = ValueObservation
            .tracking { db in
                try Logbook.isHealthSyncOn(in: db) ? HealthSyncRow.pendingCount(in: db) : 0
            }
            .removeDuplicates()
            .values(in: database)
        do {
            for try await count in pending where count > 0 {
                do {
                    try await writePendingChanges()
                } catch {
                    // Stays pending; retried on the next change or the next `sync()`.
                    Self.logger.error("Writing to Health failed: \(error)")
                }
            }
        } catch {
            Self.logger.error("Watching the log for Health sync stopped: \(error)")
        }
    }

    private static let logger = Logger(subsystem: "com.xchrisbailey.MacroMajor", category: "HealthSync")

    /// Writes every change Health hasn't seen yet. Does nothing while sync is off.
    ///
    /// A failed write stays pending for the next sync; the others still go through, and the
    /// first failure is rethrown at the end. Overlapping calls (the observer and a manual
    /// sync) are folded into one pass plus a follow-up, so a change is never sent twice
    /// at once.
    public func writePendingChanges() async throws {
        guard !isWriting else {
            needsAnotherWrite = true
            return
        }
        isWriting = true
        defer { isWriting = false }
        repeat {
            needsAnotherWrite = false
            try await writePendingChangesOnce()
        } while needsAnotherWrite
    }

    private var isWriting = false
    private var needsAnotherWrite = false

    private func writePendingChangesOnce() async throws {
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

    /// Reads in body mass that other apps (a smart scale, say) added to Health as
    /// Weigh-ins, and removes those deleted there. Samples this app wrote are skipped.
    public func readWeighIns() async throws {
        guard try logbook.isHealthSyncOn() else { return }
        let anchor = try await database.read { db in
            try SettingRow.load(Data.self, forKey: SettingRow.healthBodyMassAnchorKey, in: db)
        }
        let changes = try await store.bodyMassChanges(after: anchor)
        let calendar = logbook.calendar
        try await database.write { db in
            for sample in changes.samples where !sample.isFromThisApp {
                try Self.importSample(sample, calendar: calendar, in: db)
            }
            for sampleID in changes.deletedSampleIDs {
                let id = sampleID.uuidString.lowercased()
                try db.execute(
                    sql: "DELETE FROM weighIn WHERE id IN (SELECT weighInID FROM healthWeighInImport WHERE sampleID = ?)",
                    arguments: [id]
                )
                try db.execute(sql: "DELETE FROM healthWeighInImport WHERE sampleID = ?", arguments: [id])
            }
            try SettingRow.save(changes.anchor, forKey: SettingRow.healthBodyMassAnchorKey, in: db)
        }
    }

    /// Adds a Weigh-in for a sample not seen before. The import is recorded against the
    /// Weigh-in's stored id, which stops the triggers from queueing it to be written back.
    private static func importSample(_ sample: HealthBodyMassSample, calendar: Calendar, in db: Database) throws {
        let sampleID = sample.id.uuidString.lowercased()
        let seen = try Bool.fetchOne(
            db,
            sql: "SELECT EXISTS (SELECT 1 FROM healthWeighInImport WHERE sampleID = ?)",
            arguments: [sampleID]
        ) ?? false
        let weighIn = WeighIn(
            id: UUID(),
            day: Day(sample.date, calendar: calendar),
            weighedAt: sample.date,
            weight: Measurement(value: sample.kilograms, unit: .kilograms)
        )
        guard !seen, weighIn.isValid else { return }
        try WeighInRow(weighIn).insert(db)
        let rowID = db.lastInsertedRowID
        try db.execute(
            sql: "INSERT INTO healthWeighInImport(sampleID, weighInID) SELECT ?, id FROM weighIn WHERE rowid = ?",
            arguments: [sampleID, rowID]
        )
        try db.execute(
            sql: "DELETE FROM healthSync WHERE kind = ? AND id = (SELECT id FROM weighIn WHERE rowid = ?)",
            arguments: [HealthSyncRow.weighInKind, rowID]
        )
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

    /// Whether Health sync is on, now and whenever it's turned on or off.
    public func healthSyncOnUpdates() -> some AsyncSequence<Bool, any Error> & Sendable {
        ValueObservation
            .tracking { db in try Self.isHealthSyncOn(in: db) }
            .removeDuplicates()
            .values(in: database.writer)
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
