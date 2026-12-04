import Foundation
import GRDB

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
