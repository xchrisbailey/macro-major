import Foundation
import GRDB
import MacroMajorKit

/// The label nutrients the index keeps, per 100 g (or 100 ml) as USDA reports them.
struct NutrientAmounts {
    enum Nutrient: String {
        case energy = "1008"
        case protein = "1003"
        case fat = "1004"
        case carbs = "1005"
        case fiber = "1079"
        case sugar = "2000"
        case sodium = "1093"
        case saturatedFat = "1258"
    }

    private var values: [Nutrient: Double] = [:]

    subscript(nutrient: Nutrient) -> Double? {
        get { values[nutrient] }
        set { values[nutrient] = newValue }
    }

    /// `nil` unless calories and all three Macros are there and possible in 100 g. Label data
    /// has typos (400 g of fat per 100 g); an extra nutrient that's impossible is left unknown.
    var nutrition: Nutrition? {
        guard let calories = self[.energy], calories <= 1000,
              let protein = self[.protein], protein <= 100,
              let fat = self[.fat], fat <= 100,
              let carbs = self[.carbs], carbs <= 100
        else { return nil }
        return Nutrition(
            macros: Macros(calories: calories, protein: protein, carbs: carbs, fat: fat),
            fiber: self[.fiber].flatMap { $0 <= 100 ? $0 : nil },
            sugar: self[.sugar].flatMap { $0 <= 100 ? $0 : nil },
            // Table salt is about 39,000 mg of sodium per 100 g.
            sodium: self[.sodium].flatMap { $0 <= 40000 ? $0 : nil },
            saturatedFat: self[.saturatedFat].flatMap { $0 <= 100 ? $0 : nil }
        )
    }
}
