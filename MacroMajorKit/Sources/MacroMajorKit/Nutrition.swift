/// Calories (kcal) plus protein, carbs and fat (grams).
public struct Macros: Hashable, Sendable {
    public var calories: Double
    public var protein: Double
    public var carbs: Double
    public var fat: Double

    public init(calories: Double, protein: Double, carbs: Double, fat: Double) {
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
    }

    public static let zero = Macros(calories: 0, protein: 0, carbs: 0, fat: 0)

    /// Every value is a finite number of zero or more: something a person could have eaten.
    var isValidAmount: Bool {
        [calories, protein, carbs, fat].allSatisfy { $0.isFinite && $0 >= 0 }
    }

    public static func + (lhs: Macros, rhs: Macros) -> Macros {
        Macros(
            calories: lhs.calories + rhs.calories,
            protein: lhs.protein + rhs.protein,
            carbs: lhs.carbs + rhs.carbs,
            fat: lhs.fat + rhs.fat
        )
    }

    public static func - (lhs: Macros, rhs: Macros) -> Macros {
        Macros(
            calories: lhs.calories - rhs.calories,
            protein: lhs.protein - rhs.protein,
            carbs: lhs.carbs - rhs.carbs,
            fat: lhs.fat - rhs.fat
        )
    }
}

/// The nutrition a Log entry keeps (ADR 0003): Macros plus the extra nutrients where known.
/// Fiber, sugar and saturated fat are grams; sodium is milligrams.
public struct Nutrition: Hashable, Sendable {
    public var macros: Macros
    public var fiber: Double?
    public var sugar: Double?
    public var sodium: Double?
    public var saturatedFat: Double?

    public init(
        macros: Macros,
        fiber: Double? = nil,
        sugar: Double? = nil,
        sodium: Double? = nil,
        saturatedFat: Double? = nil
    ) {
        self.macros = macros
        self.fiber = fiber
        self.sugar = sugar
        self.sodium = sodium
        self.saturatedFat = saturatedFat
    }
}
