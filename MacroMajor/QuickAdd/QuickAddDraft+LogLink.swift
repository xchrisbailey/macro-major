import MacroMajorKit

extension QuickAddDraft {
    /// A Log link's per-serving Macros, with the ones it left out left empty so their
    /// fields can point them out.
    init(_ link: LogLink) {
        self.init(link.nutrition.macros)
        for nutrient in LogLink.Nutrient.macros where !link.givenNutrients.contains(nutrient) {
            switch nutrient {
            case .calories: calories = nil
            case .protein: protein = nil
            case .carbs: carbs = nil
            case .fat: fat = nil
            case .fiber, .sugar, .sodium, .saturatedFat: break
            }
        }
    }
}
