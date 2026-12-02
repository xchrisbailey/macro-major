import MacroMajorKit

/// A Quick add's calories and Macros as typed; an empty field counts as zero.
struct QuickAddDraft: Equatable {
    var calories: Double?
    var protein: Double?
    var carbs: Double?
    var fat: Double?

    init() {}

    init(_ macros: Macros) {
        calories = macros.calories
        protein = macros.protein
        carbs = macros.carbs
        fat = macros.fat
    }

    var macros: Macros {
        Macros(calories: calories ?? 0, protein: protein ?? 0, carbs: carbs ?? 0, fat: fat ?? 0)
    }
}
