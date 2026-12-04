import Foundation
import GRDB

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
