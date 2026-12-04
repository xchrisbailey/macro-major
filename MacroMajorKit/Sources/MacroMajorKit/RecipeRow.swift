import Foundation
import GRDB

/// A Recipe in the user database. Rows are soft-deleted (`deletedAt`) like stored Foods, so a
/// future sync can tell a deletion from a Recipe it hasn't seen; Log entries never need the
/// row (ADR 0003).
struct RecipeRow: Codable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "recipe"
    /// Lowercase text, so ids read the same in SQL, sync and debugging as `UUID.uuidString`.
    static func databaseUUIDEncodingStrategy(for column: String) -> DatabaseUUIDEncodingStrategy {
        .lowercaseString
    }

    static let ingredients = hasMany(RecipeIngredientRow.self, key: "ingredients").order(Column("position"))

    var id: UUID
    var name: String
    /// `SearchText(name).normalized`, for matching the way the other Foods are matched.
    var searchName: String
    // Yield kinds are stored; never rename them.
    var yieldKind: String
    /// Servings, or grams of the cooked dish.
    var yieldAmount: Double
    /// Grams of the cooked dish when the Recipe also has servings (`yieldKind` "servings");
    /// added later, so a Recipe with only one of them is stored as before.
    var cookedGrams: Double?
    var createdAt: Date
    var updatedAt: Date
    var deletedAt: Date?

    init(_ recipe: Recipe, createdAt: Date, updatedAt: Date) {
        id = recipe.id
        name = recipe.name
        searchName = SearchText(recipe.name).normalized
        if let servings = recipe.yield.servings {
            yieldKind = "servings"
            yieldAmount = servings
            cookedGrams = recipe.yield.cookedGrams
        } else {
            yieldKind = "cookedWeight"
            yieldAmount = recipe.yield.cookedGrams ?? 0
            cookedGrams = nil
        }
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        deletedAt = nil
    }

    func recipe(ingredients: [RecipeIngredientRow]) throws -> Recipe {
        let yield: RecipeYield
        switch yieldKind {
        case "servings": yield = RecipeYield(servings: yieldAmount, cookedGrams: cookedGrams)
        case "cookedWeight": yield = .cookedWeight(grams: yieldAmount)
        default: throw CorruptRowError(table: Self.databaseTableName, id: id)
        }
        return Recipe(
            id: id,
            name: name,
            ingredients: try ingredients.map { try $0.ingredient() },
            yield: yield
        )
    }

    static func registerMigration(in migrator: inout DatabaseMigrator) {
        migrator.registerMigration("recipes") { db in
            try db.create(table: databaseTableName) { t in
                t.primaryKey("id", .text)
                t.column("name", .text).notNull()
                t.column("searchName", .text).notNull()
                t.column("yieldKind", .text).notNull()
                t.column("yieldAmount", .double).notNull()
                t.column("createdAt", .datetime).notNull()
                t.column("updatedAt", .datetime).notNull()
                t.column("deletedAt", .datetime)
            }
            try db.create(table: RecipeIngredientRow.databaseTableName, options: .withoutRowID) { t in
                t.column("recipeId", .text).notNull()
                    .references(databaseTableName, onDelete: .cascade)
                t.column("position", .integer).notNull()
                t.column("foodSource", .text).notNull()
                t.column("foodIdentifier", .text).notNull()
                t.column("name", .text).notNull()
                t.column("portionKind", .text).notNull()
                t.column("portionAmount", .double).notNull()
                t.column("portionMeasureName", .text)
                t.column("portionMeasureGrams", .double)
                t.column("calories", .double).notNull()
                t.column("protein", .double).notNull()
                t.column("carbs", .double).notNull()
                t.column("fat", .double).notNull()
                t.column("fiber", .double)
                t.column("sugar", .double)
                t.column("sodium", .double)
                t.column("saturatedFat", .double)
                t.primaryKey(["recipeId", "position"])
            }
        }
    }

    /// Lets a Recipe with servings also keep its cooked weight. Registered after every
    /// earlier migration so existing databases apply it last.
    static func registerCookedWeightMigration(in migrator: inout DatabaseMigrator) {
        migrator.registerMigration("recipeCookedWeight") { db in
            try db.alter(table: databaseTableName) { t in
                t.add(column: "cookedGrams", .double)
            }
        }
    }
}
