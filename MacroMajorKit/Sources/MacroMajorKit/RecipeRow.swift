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
    var createdAt: Date
    var updatedAt: Date
    var deletedAt: Date?

    init(_ recipe: Recipe, createdAt: Date, updatedAt: Date) {
        id = recipe.id
        name = recipe.name
        searchName = SearchText(recipe.name).normalized
        switch recipe.yield {
        case .servings(let servings):
            yieldKind = "servings"
            yieldAmount = servings
        case .cookedWeight(let grams):
            yieldKind = "cookedWeight"
            yieldAmount = grams
        }
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        deletedAt = nil
    }

    func recipe(ingredients: [RecipeIngredientRow]) throws -> Recipe {
        let yield: RecipeYield
        switch yieldKind {
        case "servings": yield = .servings(yieldAmount)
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
}

/// One ingredient of a Recipe, in the order the user added them, with the nutrition of its
/// Portion as it was when added. Portions use the Log entry's columns (`PortionColumns`).
struct RecipeIngredientRow: Codable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "recipeIngredient"
    static func databaseUUIDEncodingStrategy(for column: String) -> DatabaseUUIDEncodingStrategy {
        .lowercaseString
    }

    var recipeId: UUID
    var position: Int
    /// A `FoodSource` raw value.
    var foodSource: String
    var foodIdentifier: String
    var name: String
    var portionKind: String
    var portionAmount: Double
    var portionMeasureName: String?
    var portionMeasureGrams: Double?
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var fiber: Double?
    var sugar: Double?
    var sodium: Double?
    var saturatedFat: Double?

    init(_ ingredient: RecipeIngredient, recipeId: UUID, position: Int) {
        self.recipeId = recipeId
        self.position = position
        foodSource = ingredient.food.source.rawValue
        foodIdentifier = ingredient.food.identifier
        name = ingredient.name
        let portion = PortionColumns(ingredient.portion)
        portionKind = portion.kind
        portionAmount = portion.amount
        portionMeasureName = portion.measure?.name
        portionMeasureGrams = portion.measure?.grams
        calories = ingredient.nutrition.macros.calories
        protein = ingredient.nutrition.macros.protein
        carbs = ingredient.nutrition.macros.carbs
        fat = ingredient.nutrition.macros.fat
        fiber = ingredient.nutrition.fiber
        sugar = ingredient.nutrition.sugar
        sodium = ingredient.nutrition.sodium
        saturatedFat = ingredient.nutrition.saturatedFat
    }

    func ingredient() throws -> RecipeIngredient {
        let measure = portionMeasureName.flatMap { name in
            portionMeasureGrams.map { Measure(name: name, grams: $0) }
        }
        guard let source = FoodSource(rawValue: foodSource),
              let portion = PortionColumns(kind: portionKind, amount: portionAmount, measure: measure).portion
        else { throw CorruptRowError(table: Self.databaseTableName, id: recipeId) }
        return RecipeIngredient(
            food: FoodReference(source: source, identifier: foodIdentifier),
            name: name,
            portion: portion,
            nutrition: Nutrition(
                macros: Macros(calories: calories, protein: protein, carbs: carbs, fat: fat),
                fiber: fiber,
                sugar: sugar,
                sodium: sodium,
                saturatedFat: saturatedFat
            )
        )
    }
}

/// A Recipe row with its ingredients.
struct RecipeInfo: Decodable, FetchableRecord {
    var recipe: RecipeRow
    var ingredients: [RecipeIngredientRow]

    func domainRecipe() throws -> Recipe {
        try recipe.recipe(ingredients: ingredients)
    }
}
