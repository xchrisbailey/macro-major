import Foundation
import GRDB

/// What Health still needs to hear about one Log entry or app Weigh-in.
///
/// SQLite triggers keep this table current on every insert, update and delete, so whatever
/// writes the log (logging, edits, copies, Saved meals, Text log) is mirrored without
/// calling into Health sync, and changes made while sync is off are caught up once it's on.
///
/// Ids are copied from the source tables in SQL and matched back by join, so this table
/// never depends on how those tables encode their UUIDs.
struct HealthSyncRow: FetchableRecord, Sendable {
    static let databaseTableName = "healthSync"

    // Kinds are stored in the user database; never rename them.
    static let logEntryKind = "logEntry"
    static let weighInKind = "weighIn"

    var rowID: Int64
    var kind: String
    /// The Log entry's or Weigh-in's id.
    var id: UUID
    /// Goes up with every change; Health replaces its copy when this is higher.
    var version: Int
    /// The version Health has; 0 when nothing was written yet.
    var writtenVersion: Int
    var isDeleted: Bool

    init(row: Row) throws {
        rowID = row["rowid"]
        kind = row["kind"]
        id = row["id"]
        version = row["version"]
        writtenVersion = row["writtenVersion"]
        isDeleted = row["isDeleted"]
    }

    static func pending(in db: Database) throws -> [HealthSyncRow] {
        try fetchAll(db, sql: "SELECT rowid, * FROM healthSync WHERE version > writtenVersion ORDER BY rowid")
    }

    static func pendingCount(in db: Database) throws -> Int {
        try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM healthSync WHERE version > writtenVersion") ?? 0
    }

    static func registerMigration(in migrator: inout DatabaseMigrator) {
        migrator.registerMigration("healthSync") { db in
            try db.create(table: databaseTableName) { t in
                t.column("kind", .text).notNull()
                t.column("id", .blob).notNull() // BLOB affinity: stored exactly as the source table has it
                t.column("version", .integer).notNull()
                t.column("writtenVersion", .integer).notNull().defaults(to: 0)
                t.column("isDeleted", .boolean).notNull().defaults(to: false)
                t.primaryKey(["kind", "id"])
            }
            // Weigh-ins read from Health, keyed by Health's sample id (lowercase text). Rows
            // stay after the Weigh-in is deleted in the app so the sample isn't read in again.
            try db.create(table: "healthWeighInImport") { t in
                t.primaryKey("sampleID", .text)
                t.column("weighInID", .blob).notNull().unique()
            }
            // Everything logged before this migration still needs writing.
            try db.execute(sql: """
                INSERT INTO healthSync(kind, id, version) SELECT '\(logEntryKind)', id, 1 FROM logEntry;
                INSERT INTO healthSync(kind, id, version) SELECT '\(weighInKind)', id, 1 FROM weighIn;
                """)
            try createTriggers(kind: logEntryKind, table: LogEntryRow.databaseTableName, condition: nil, in: db)
            // Weigh-ins that came from Health aren't written back to it.
            try createTriggers(
                kind: weighInKind,
                table: WeighInRow.databaseTableName,
                condition: "NOT EXISTS (SELECT 1 FROM healthWeighInImport WHERE weighInID = NEW.id)",
                in: db
            )
        }
    }

    private static func createTriggers(kind: String, table: String, condition: String?, in db: Database) throws {
        let when = condition.map { "WHEN \($0)" } ?? ""
        let changed = """
            INSERT INTO healthSync(kind, id, version) VALUES ('\(kind)', NEW.id, 1)
            ON CONFLICT(kind, id) DO UPDATE SET version = version + 1, isDeleted = 0;
            """
        try db.execute(sql: """
            CREATE TRIGGER \(table)HealthSyncInsert AFTER INSERT ON \(table) \(when) BEGIN \(changed) END;
            CREATE TRIGGER \(table)HealthSyncUpdate AFTER UPDATE ON \(table) \(when) BEGIN \(changed) END;
            CREATE TRIGGER \(table)HealthSyncDelete AFTER DELETE ON \(table) BEGIN
                UPDATE healthSync SET version = version + 1, isDeleted = 1 WHERE kind = '\(kind)' AND id = OLD.id;
            END;
            """)
    }
}
