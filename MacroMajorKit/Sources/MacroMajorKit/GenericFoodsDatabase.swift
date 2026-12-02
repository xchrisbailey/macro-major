import Foundation
import GRDB

public enum GenericFoodsDatabaseError: Error, Hashable, Sendable {
    /// The file was built for a different version of the app.
    case unsupportedSchemaVersion(String?)
}

/// The read-only Generic foods database shipped in the app bundle, built from USDA
/// Foundation Foods, SR Legacy and FNDDS by `build-food-databases`.
public struct GenericFoodsDatabase: Sendable {
    /// The file name the app bundles it under.
    public static let resourceName = "GenericFoods"
    public static let resourceExtension = "sqlite"

    let reader: DatabaseQueue

    /// Opens a built database read-only. The file must have been written in rollback-journal
    /// mode, because the bundle is read-only and WAL needs a writable side file.
    public static func open(at url: URL) throws -> GenericFoodsDatabase {
        var configuration = Configuration()
        configuration.readonly = true
        let reader = try DatabaseQueue(path: url.path, configuration: configuration)
        let version = try reader.read { db in
            try String.fetchOne(db, sql: "SELECT value FROM metadata WHERE key = 'schemaVersion'")
        }
        guard version == GenericFoodsSchema.version else {
            throw GenericFoodsDatabaseError.unsupportedSchemaVersion(version)
        }
        return GenericFoodsDatabase(reader: reader)
    }

    /// The Generic food `reference` points at, or `nil` if it isn't in this release.
    public func food(for reference: FoodReference) async throws -> Food? {
        guard reference.source == .generic, let id = Int64(reference.identifier) else { return nil }
        return try await foods(withIDs: [id])[id]
    }

    /// Generic foods matching every word of `query` as a word prefix of their name or search
    /// aliases, best first by `MatchTier` of the name (an alias-only match ranks last), shorter
    /// names first in each tier.
    func search(_ query: SearchText, limit: Int) async throws -> [Food] {
        guard let pattern = FTS5Pattern(matchingAllPrefixesIn: query.normalized) else { return [] }
        let tier = MatchTier.sql(rankingColumn: "food.searchName", query: query)
        return try await reader.read { db in
            let rows = try GenericFoodRow.fetchAll(db, sql: """
                SELECT food.* FROM food
                JOIN \(GenericFoodsSchema.searchTable) ON \(GenericFoodsSchema.searchTable).rowid = food.id
                WHERE \(GenericFoodsSchema.searchTable) MATCH ?
                ORDER BY \(tier.sql), length(food.name), food.name
                LIMIT ?
                """, arguments: StatementArguments([pattern.rawPattern] + tier.arguments) + [limit])
            return try Self.foods(from: rows, in: db)
        }
    }

    /// The Generic foods with `ids` that are in this release, by id.
    func foods(withIDs ids: [Int64]) async throws -> [Int64: Food] {
        guard !ids.isEmpty else { return [:] }
        return try await reader.read { db in
            let rows = try GenericFoodRow.filter(ids.contains(Column("id"))).fetchAll(db)
            let foods = try Self.foods(from: rows, in: db)
            return Dictionary(uniqueKeysWithValues: zip(rows.map(\.id), foods))
        }
    }

    private static func foods(from rows: [GenericFoodRow], in db: Database) throws -> [Food] {
        let measures = try Dictionary(
            grouping: GenericMeasureRow
                .filter(rows.map(\.id).contains(Column("foodId")))
                .order(Column("foodId"), Column("position"))
                .fetchAll(db),
            by: \.foodId
        )
        return rows.map { row in
            row.food(measures: measures[row.id, default: []].map { Measure(name: $0.name, grams: $0.grams) })
        }
    }
}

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

package struct GenericFoodRow: Codable, FetchableRecord, PersistableRecord, Sendable {
    package static let databaseTableName = "food"

    package var id: Int64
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
    package var aliases: String

    package init(id: Int64, name: String, nutritionPer100Grams nutrition: Nutrition, aliases: [String] = []) {
        self.id = id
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
        self.aliases = aliases.joined(separator: "; ")
    }

    func food(measures: [Measure]) -> Food {
        Food(
            reference: FoodReference(source: .generic, identifier: String(id)),
            name: name,
            nutritionPer100Grams: Nutrition(
                macros: Macros(calories: calories, protein: protein, carbs: carbs, fat: fat),
                fiber: fiber,
                sugar: sugar,
                sodium: sodium,
                saturatedFat: saturatedFat
            ),
            measures: measures
        )
    }
}

package struct GenericMeasureRow: Codable, FetchableRecord, PersistableRecord, Sendable {
    package static let databaseTableName = "measure"

    package var foodId: Int64
    package var position: Int
    package var name: String
    package var grams: Double

    package init(foodId: Int64, position: Int, name: String, grams: Double) {
        self.foodId = foodId
        self.position = position
        self.name = name
        self.grams = grams
    }
}
