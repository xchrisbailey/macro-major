import Foundation
import GRDB

/// One user setting as text, keyed by name. Settings are few and change rarely, so a
/// key-value table saves a migration per setting. Structured settings are stored as JSON.
struct SettingRow: Codable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "setting"

    var key: String
    var value: String

    static let unitSystemKey = "unitSystem"
    static let setupKey = "setup"
    static let setupSkippedKey = "setupSkipped"
    static let goalKey = "goal"
    static let macroSplitKey = "macroSplit"
    static let expenditureKey = "expenditure"
    static let healthSyncKey = "healthSync"
    static let healthBodyMassAnchorKey = "healthBodyMassAnchor"
    static let checkInWeekdayKey = "checkInWeekday"
    static let remindersKey = "reminders"

    static func registerMigration(in migrator: inout DatabaseMigrator) {
        migrator.registerMigration("settings") { db in
            try db.create(table: databaseTableName) { t in
                t.primaryKey("key", .text)
                t.column("value", .text).notNull()
            }
        }
    }

    static func save(_ value: some Encodable, forKey key: String, in db: Database) throws {
        let json = try JSONEncoder().encode(value)
        try SettingRow(key: key, value: String(decoding: json, as: UTF8.self)).upsert(db)
    }

    /// The decoded setting, or `nil` when it was never saved.
    static func load<Value: Decodable>(_ type: Value.Type, forKey key: String, in db: Database) throws -> Value? {
        guard let row = try fetchOne(db, key: key) else { return nil }
        return try JSONDecoder().decode(type, from: Data(row.value.utf8))
    }
}
