import Foundation
import GRDB

/// One Day's mark. Keyed by a UUID like every user table (ADR 0002), with the Day unique.
struct DayMarkRow: Codable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "dayMark"
    static func databaseUUIDEncodingStrategy(for column: String) -> DatabaseUUIDEncodingStrategy {
        .lowercaseString
    }

    var id: UUID
    var day: String
    var mark: String

    static func registerMigration(in migrator: inout DatabaseMigrator) {
        migrator.registerMigration("dayMarks") { db in
            try db.create(table: databaseTableName) { t in
                t.primaryKey("id", .text)
                t.column("day", .text).notNull().unique()
                t.column("mark", .text).notNull()
            }
        }
    }
}
