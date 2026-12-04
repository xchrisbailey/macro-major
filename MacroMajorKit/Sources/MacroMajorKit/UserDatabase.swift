import Foundation
import GRDB

/// The user's own data: Log entries, Targets and (in later tickets) everything else the
/// user creates. Primary keys are UUIDs stored as lowercase text so iCloud sync can be
/// added without migrating identifiers (ADR 0002).
public struct UserDatabase: Sendable {
    let writer: any DatabaseWriter

    init(writer: any DatabaseWriter) throws {
        self.writer = writer
        try Self.migrator.migrate(writer)
    }

    /// A throwaway database for tests and previews.
    public static func inMemory() throws -> UserDatabase {
        try UserDatabase(writer: DatabaseQueue())
    }

    /// Opens (creating if needed) the database file at `url`.
    public static func open(at url: URL) throws -> UserDatabase {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        return try UserDatabase(writer: DatabasePool(path: url.path))
    }

    /// The app's database in Application Support, which device backups include.
    public static func openDefault() throws -> UserDatabase {
        let directory = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        return try open(at: directory.appending(path: "UserDatabase/user.sqlite"))
    }

    private static var migrator: DatabaseMigrator {
        var migrator = DatabaseMigrator()
        #if DEBUG
        migrator.eraseDatabaseOnSchemaChange = true
        #endif
        migrator.registerMigration("v1") { db in
            try db.create(table: LogEntryRow.databaseTableName) { t in
                t.primaryKey("id", .text)
                t.column("day", .text).notNull().indexed()
                t.column("meal", .text).notNull()
                t.column("foodSource", .text)
                t.column("foodIdentifier", .text)
                t.column("name", .text)
                t.column("calories", .double).notNull()
                t.column("protein", .double).notNull()
                t.column("carbs", .double).notNull()
                t.column("fat", .double).notNull()
                t.column("fiber", .double)
                t.column("sugar", .double)
                t.column("sodium", .double)
                t.column("saturatedFat", .double)
                t.column("loggedAt", .datetime).notNull()
            }
            // Targets history: each row applies from its Day until the next row's Day.
            try db.create(table: TargetsRow.databaseTableName) { t in
                t.primaryKey("id", .text)
                t.column("effectiveFrom", .text).notNull().unique()
                t.column("calories", .double).notNull()
                t.column("protein", .double).notNull()
                t.column("carbs", .double).notNull()
                t.column("fat", .double).notNull()
            }
        }
        WeighInRow.registerMigration(in: &migrator)
        SettingRow.registerMigration(in: &migrator)
        migrator.registerMigration("logEntryPortion") { db in
            try db.alter(table: LogEntryRow.databaseTableName) { t in
                t.add(column: "portionKind", .text)
                t.add(column: "portionAmount", .double)
            }
        }
        // A Measure has no identity of its own in the food databases, so a Log entry keeps
        // the one it was logged in: its name and the weight of one.
        migrator.registerMigration("logEntryPortionMeasure") { db in
            try db.alter(table: LogEntryRow.databaseTableName) { t in
                t.add(column: "portionMeasureName", .text)
                t.add(column: "portionMeasureGrams", .double)
            }
        }
        StoredFoodRow.registerMigration(in: &migrator)
        SavedMealRow.registerMigration(in: &migrator)
        HealthSyncRow.registerMigration(in: &migrator)
        RecipeRow.registerMigration(in: &migrator)
        DayMarkRow.registerMigration(in: &migrator)
        CheckInRow.registerMigration(in: &migrator)
        RecipeRow.registerCookedWeightMigration(in: &migrator)
        return migrator
    }
}
