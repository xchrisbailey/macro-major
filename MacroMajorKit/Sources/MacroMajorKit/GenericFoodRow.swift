import Foundation
import GRDB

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
