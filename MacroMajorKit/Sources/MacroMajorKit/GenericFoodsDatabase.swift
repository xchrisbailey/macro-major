import Foundation
import GRDB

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
        let reader = try DatabaseQueue(path: url.path(percentEncoded: false), configuration: configuration)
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
