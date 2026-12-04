import Foundation
import GRDB

/// The Generic foods database's tables. The builder creates them and the app reads them, so
/// both sides share this one definition.
package enum GenericFoodsSchema {
    /// Bumped whenever the tables change; the app refuses files built for another version.
    package static let version = "2"
    package static let searchTable = "foodSearch"

    package static func create(in db: Database) throws {
        try db.create(table: "metadata") { t in
            t.primaryKey("key", .text)
            t.column("value", .text).notNull()
        }
        // `id` is the USDA FDC id, the Food's stable identifier across releases.
        try db.create(table: GenericFoodRow.databaseTableName) { t in
            t.primaryKey("id", .integer)
            t.column("name", .text).notNull()
            t.column("searchName", .text).notNull()
            t.column("calories", .double).notNull()
            t.column("protein", .double).notNull()
            t.column("carbs", .double).notNull()
            t.column("fat", .double).notNull()
            t.column("fiber", .double)
            t.column("sugar", .double)
            t.column("sodium", .double)
            t.column("saturatedFat", .double)
            // Other names people search for, such as "flat white" on the latte; never shown.
            t.column("aliases", .text).notNull().defaults(to: "")
        }
        try db.create(table: GenericMeasureRow.databaseTableName, options: .withoutRowID) { t in
            t.column("foodId", .integer).notNull().references(GenericFoodRow.databaseTableName)
            t.column("position", .integer).notNull()
            t.column("name", .text).notNull()
            t.column("grams", .double).notNull()
            t.primaryKey(["foodId", "position"])
        }
        try db.execute(
            sql: "INSERT INTO metadata (key, value) VALUES ('schemaVersion', ?)",
            arguments: [version]
        )
    }

    /// Builds the full-text index over the Food names already inserted. External content, so
    /// the names aren't stored twice.
    package static func createSearchIndex(in db: Database) throws {
        try db.create(virtualTable: searchTable, using: FTS5()) { t in
            t.tokenizer = .unicode61(diacritics: .remove)
            t.content = GenericFoodRow.databaseTableName
            t.contentRowID = "id"
            t.column("name")
            t.column("aliases")
        }
        try db.execute(sql: """
            INSERT INTO \(searchTable)(rowid, name, aliases)
            SELECT id, name, aliases FROM \(GenericFoodRow.databaseTableName)
            """)
        try db.execute(sql: "INSERT INTO \(searchTable)(\(searchTable)) VALUES ('optimize')")
    }
}
