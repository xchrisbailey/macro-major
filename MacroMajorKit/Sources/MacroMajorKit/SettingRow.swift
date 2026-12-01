import GRDB

/// One user setting as text, keyed by name. Settings are few and change rarely, so a
/// key-value table saves a migration per setting.
struct SettingRow: Codable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "setting"

    var key: String
    var value: String

    static let unitSystemKey = "unitSystem"

    static func registerMigration(in migrator: inout DatabaseMigrator) {
        migrator.registerMigration("settings") { db in
            try db.create(table: databaseTableName) { t in
                t.primaryKey("key", .text)
                t.column("value", .text).notNull()
            }
        }
    }
}
