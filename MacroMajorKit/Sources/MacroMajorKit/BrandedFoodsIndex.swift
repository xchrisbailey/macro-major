import Foundation
import GRDB

public enum BrandedFoodsIndexError: Error, Hashable, Sendable {
    /// The file was built for a different version of the app.
    case unsupportedSchemaVersion(String?)
}

/// The read-only branded foods index, built from USDA Branded Foods by `build-food-databases`
/// and kept outside the app bundle (ADR 0001).
///
/// A Branded food is identified by its barcode in `Barcode`'s canonical form rather than its
/// USDA FDC id: USDA issues a new FDC id whenever a product's record is updated, but the
/// barcode stays, so Log entries still find the Food after the index is refreshed.
public struct BrandedFoodsIndex: Sendable {
    /// The file name the index is delivered under.
    public static let fileName = "BrandedFoods.sqlite"

    let reader: DatabaseQueue

    /// Opens a built index read-only. The file must have been written in rollback-journal
    /// mode, because where it's delivered may be read-only and WAL needs a writable side file.
    public static func open(at url: URL) throws -> BrandedFoodsIndex {
        var configuration = Configuration()
        configuration.readonly = true
        let reader = try DatabaseQueue(path: url.path, configuration: configuration)
        let version = try reader.read { db in
            try String.fetchOne(db, sql: "SELECT value FROM metadata WHERE key = 'schemaVersion'")
        }
        guard version == BrandedFoodsSchema.version else {
            throw BrandedFoodsIndexError.unsupportedSchemaVersion(version)
        }
        return BrandedFoodsIndex(reader: reader)
    }

    /// The Branded food `reference` points at, or `nil` if it isn't in this release.
    public func food(for reference: FoodReference) async throws -> Food? {
        guard reference.source == .branded, let barcode = Barcode(reference.identifier) else { return nil }
        return try await food(for: barcode)?.food
    }

    /// The Branded food with `barcode`, and its package serving when the label gives one.
    /// Every package size of a product finds the same Food.
    public func food(for barcode: Barcode) async throws -> (food: Food, serving: Measure?)? {
        try await reader.read { db in
            try BrandedFoodRow.fetchOne(db, sql: """
                SELECT food.* FROM food
                JOIN \(BrandedFoodsSchema.barcodeTable) ON \(BrandedFoodsSchema.barcodeTable).foodId = food.id
                WHERE \(BrandedFoodsSchema.barcodeTable).code = ?
                """, arguments: [barcode.digits])
                .map { ($0.food, $0.serving) }
        }
    }

    /// The Branded foods `references` point at that are in this release, by reference. A
    /// refreshed index may have folded a product into another package size's Food, so the
    /// Food found can carry a different reference from the one asked for.
    func foods(for references: [FoodReference]) async throws -> [FoodReference: Food] {
        let barcodes = references.filter { $0.source == .branded }.compactMap { Barcode($0.identifier) }
        guard !barcodes.isEmpty else { return [:] }
        return try await reader.read { db in
            var found: [FoodReference: Food] = [:]
            let rows = try Row.fetchAll(db, sql: """
                SELECT \(BrandedFoodsSchema.barcodeTable).code AS askedFor, food.* FROM food
                JOIN \(BrandedFoodsSchema.barcodeTable) ON \(BrandedFoodsSchema.barcodeTable).foodId = food.id
                WHERE \(BrandedFoodsSchema.barcodeTable).code IN (\(databaseQuestionMarks(count: barcodes.count)))
                """, arguments: StatementArguments(barcodes.map(\.digits)))
            for row in rows {
                found[FoodReference(source: .branded, identifier: row["askedFor"])] = try BrandedFoodRow(row: row).food
            }
            return found
        }
    }

    /// Queries shorter than this find no Branded foods. One or two letters match a large
    /// share of 400,000 products, and ranking them all takes too long for type-ahead.
    public static let minimumQueryLength = 3

    /// Branded foods whose name or brand has every word of `query` as a word prefix, best
    /// first by `MatchTier`, shorter names first in each tier.
    func search(_ query: SearchText, limit: Int) async throws -> [Food] {
        guard query.words.joined().count >= Self.minimumQueryLength,
              let pattern = FTS5Pattern(matchingAllPrefixesIn: query.normalized)
        else { return [] }
        let tier = MatchTier.sql(rankingColumn: "food.searchName", query: query)
        return try await reader.read { db in
            try BrandedFoodRow.fetchAll(db, sql: """
                SELECT food.* FROM food
                JOIN \(BrandedFoodsSchema.searchTable) ON \(BrandedFoodsSchema.searchTable).rowid = food.id
                WHERE \(BrandedFoodsSchema.searchTable) MATCH ?
                ORDER BY \(tier.sql), length(food.name), food.name
                LIMIT ?
                """, arguments: StatementArguments([pattern.rawPattern] + tier.arguments) + [limit])
                .map(\.food)
        }
    }
}

extension BrandedFoodsIndex: Equatable {
    /// Two values are equal when they read the same open file, so a refreshed pack that was
    /// reopened counts as a change.
    public static func == (lhs: BrandedFoodsIndex, rhs: BrandedFoodsIndex) -> Bool {
        lhs.reader === rhs.reader
    }
}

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

package struct BrandedFoodRow: Codable, FetchableRecord, PersistableRecord, Sendable {
    package static let databaseTableName = "food"

    package var id: Int64
    package var barcode: String
    package var name: String
    package var searchName: String
    package var calories: Double
    package var protein: Double
    package var carbs: Double
    package var fat: Double
    package var fiber: Double?
    package var sugar: Double?
    package var sodium: Double?
    package var saturatedFat: Double?
    package var servingName: String?
    package var servingGrams: Double?

    package init(id: Int64, barcode: Barcode, name: String, nutritionPer100Grams nutrition: Nutrition, serving: Measure?) {
        self.id = id
        self.barcode = barcode.digits
        self.name = name
        searchName = SearchText(name).normalized
        calories = nutrition.macros.calories
        protein = nutrition.macros.protein
        carbs = nutrition.macros.carbs
        fat = nutrition.macros.fat
        fiber = nutrition.fiber
        sugar = nutrition.sugar
        sodium = nutrition.sodium
        saturatedFat = nutrition.saturatedFat
        servingName = serving?.name
        servingGrams = serving?.grams
    }

    var serving: Measure? {
        guard let servingName, let servingGrams else { return nil }
        return Measure(name: servingName, grams: servingGrams)
    }

    var food: Food {
        Food(
            reference: FoodReference(source: .branded, identifier: barcode),
            name: name,
            nutritionPer100Grams: Nutrition(
                macros: Macros(calories: calories, protein: protein, carbs: carbs, fat: fat),
                fiber: fiber,
                sugar: sugar,
                sodium: sodium,
                saturatedFat: saturatedFat
            ),
            measures: serving.map { [$0] } ?? []
        )
    }
}
