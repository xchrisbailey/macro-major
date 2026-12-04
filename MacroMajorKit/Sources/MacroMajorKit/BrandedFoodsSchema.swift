import Foundation
import GRDB

/// The branded foods index's tables. The builder creates them and the app reads them, so both
/// sides share this one definition.
package enum BrandedFoodsSchema {
    /// Bumped whenever the tables change; the app refuses files built for another version.
    package static let version = "1"
    package static let searchTable = "foodSearch"
    package static let barcodeTable = "barcode"

    package static func create(in db: Database) throws {
        try db.create(table: "metadata") { t in
            t.primaryKey("key", .text)
            t.column("value", .text).notNull()
        }
        // `id` is the kept record's USDA FDC id; `barcode` is the Food's identifier.
        try db.create(table: BrandedFoodRow.databaseTableName) { t in
            t.primaryKey("id", .integer)
            t.column("barcode", .text).notNull()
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
            t.column("servingName", .text)
            t.column("servingGrams", .double)
        }
        // Every barcode of every package size, pointing at the one Food for the product.
        try db.create(table: barcodeTable, options: .withoutRowID) { t in
            t.primaryKey("code", .text)
            t.column("foodId", .integer).notNull()
        }
        try db.execute(
            sql: "INSERT INTO metadata (key, value) VALUES ('schemaVersion', ?)",
            arguments: [version]
        )
    }

    /// Builds the full-text index over the names already inserted. External content, so the
    /// names aren't stored twice; names carry the brand, so brands are searchable too.
    package static func createSearchIndex(in db: Database) throws {
        try db.create(virtualTable: searchTable, using: FTS5()) { t in
            t.tokenizer = .unicode61(diacritics: .remove)
            t.content = BrandedFoodRow.databaseTableName
            t.contentRowID = "id"
            t.column("name")
        }
        try db.execute(sql: "INSERT INTO \(searchTable)(rowid, name) SELECT id, name FROM \(BrandedFoodRow.databaseTableName)")
        try db.execute(sql: "INSERT INTO \(searchTable)(\(searchTable)) VALUES ('optimize')")
    }
}
