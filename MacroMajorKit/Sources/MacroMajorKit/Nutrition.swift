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

    /// Every value is a finite number of zero or more. A nutrient left out stays unknown.
    var hasValidAmounts: Bool {
        macros.isValidAmount && [fiber, sugar, sodium, saturatedFat].allSatisfy { value in
            guard let value else { return true }
            return value.isFinite && value >= 0
        }
    }

    /// Whether this carries anything a person could have eaten, in calories, a Macro or
    /// an extra nutrient. A Log link with nothing in it is rejected, and so is a Quick add.
    public var hasSomeNutrition: Bool {
        macros != .zero || [fiber, sugar, sodium, saturatedFat].contains { ($0 ?? 0) > 0 }
    }

    /// Every nutrient multiplied by `factor`, such as a Log link's servings; nutrients the
    /// sender didn't know stay unknown.
    public func scaled(by factor: Double) -> Nutrition {
        Nutrition(
            macros: Macros(
                calories: macros.calories * factor,
                protein: macros.protein * factor,
                carbs: macros.carbs * factor,
                fat: macros.fat * factor
            ),
            fiber: fiber.map { $0 * factor },
            sugar: sugar.map { $0 * factor },
            sodium: sodium.map { $0 * factor },
            saturatedFat: saturatedFat.map { $0 * factor }
        )
    }
}
