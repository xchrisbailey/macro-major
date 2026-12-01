import GRDB

extension Logbook {
    /// The units the user chose for weight and height, or `nil` before they chose.
    public func unitSystem() throws -> UnitSystem? {
        try database.writer.read { db in try Self.unitSystem(in: db) }
    }

    public func setUnitSystem(_ unitSystem: UnitSystem) throws {
        try database.writer.write { db in
            try SettingRow(key: SettingRow.unitSystemKey, value: unitSystem.rawValue).upsert(db)
        }
    }

    /// The chosen units now, then again whenever they change.
    public func unitSystemUpdates() -> some AsyncSequence<UnitSystem?, any Error> & Sendable {
        ValueObservation
            .tracking { db in try Self.unitSystem(in: db) }
            .removeDuplicates()
            .values(in: database.writer)
    }

    static func unitSystem(in db: Database) throws -> UnitSystem? {
        try SettingRow.fetchOne(db, key: SettingRow.unitSystemKey).flatMap { UnitSystem(rawValue: $0.value) }
    }
}
