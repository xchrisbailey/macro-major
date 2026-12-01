import Foundation
import MacroMajorKit

/// The Custom food form's fields while the user types: numbers stay empty until entered.
struct CustomFoodDraft: Equatable {
    enum Basis: Hashable, CaseIterable {
        case serving
        case per100Grams
    }

    var name: String
    var basis = Basis.serving
    var servingName = ""
    var servingGrams: Double?
    var calories: Double?
    var protein: Double?
    var carbs: Double?
    var fat: Double?
    var fiber: Double?
    var sugar: Double?
    var saturatedFat: Double?
    var sodium: Double?
    var measures: [MeasureDraft] = []

    init(name: String = "") {
        self.name = name
    }

    init(_ food: CustomFood) {
        name = food.name
        switch food.basis {
        case .per100Grams:
            basis = .per100Grams
        case .serving(let serving):
            basis = .serving
            servingName = serving.name
            servingGrams = serving.grams
        }
        calories = food.nutrition.macros.calories
        protein = food.nutrition.macros.protein
        carbs = food.nutrition.macros.carbs
        fat = food.nutrition.macros.fat
        fiber = food.nutrition.fiber
        sugar = food.nutrition.sugar
        saturatedFat = food.nutrition.saturatedFat
        sodium = food.nutrition.sodium
        measures = food.measures.map(MeasureDraft.init)
    }

    /// The serving's name when the user leaves it blank.
    static let defaultServingName = String(localized: "serving", comment: "Name of a Custom food's serving when the user doesn't give one.")

    /// The Custom food these fields describe, or `nil` while something required is missing:
    /// a name, calories, the serving's weight, or half of a Measure.
    func customFood(id: UUID, barcode: String?) -> CustomFood? {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, let calories else { return nil }
        let basis: CustomFood.NutritionBasis
        switch self.basis {
        case .per100Grams:
            basis = .per100Grams
        case .serving:
            guard let servingGrams else { return nil }
            let trimmed = servingName.trimmingCharacters(in: .whitespacesAndNewlines)
            basis = .serving(Measure(name: trimmed.isEmpty ? Self.defaultServingName : trimmed, grams: servingGrams))
        }
        var measures: [Measure] = []
        for draft in self.measures where !draft.isBlank {
            guard let measure = draft.measure else { return nil }
            measures.append(measure)
        }
        return CustomFood(
            id: id,
            name: name,
            basis: basis,
            nutrition: Nutrition(
                macros: Macros(calories: calories, protein: protein ?? 0, carbs: carbs ?? 0, fat: fat ?? 0),
                fiber: fiber,
                sugar: sugar,
                sodium: sodium,
                saturatedFat: saturatedFat
            ),
            measures: measures,
            barcode: barcode
        )
    }
}
