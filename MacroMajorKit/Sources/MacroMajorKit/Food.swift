/// Anything with known nutrition that can be logged, from exactly one Food source.
public struct Food: Identifiable, Hashable, Sendable {
    public var reference: FoodReference
    public var name: String
    /// Nutrition in 100 g of the Food; every Portion is computed from it.
    public var nutritionPer100Grams: Nutrition
    /// Household units the Food can be logged in, such as "cup, chopped".
    public var measures: [Measure]

    public init(reference: FoodReference, name: String, nutritionPer100Grams: Nutrition, measures: [Measure] = []) {
        self.reference = reference
        self.name = name
        self.nutritionPer100Grams = nutritionPer100Grams
        self.measures = measures
    }

    public var id: FoodReference { reference }

    public var source: FoodSource { reference.source }

    /// The nutrition in `portion` of this Food.
    public func nutrition(for portion: Portion) -> Nutrition {
        nutritionPer100Grams.scaled(by: portion.grams / 100)
    }
}

/// A named household unit a Food can be logged in, with the weight of one of it.
public struct Measure: Hashable, Sendable {
    /// The unit without a count, such as "cup, chopped" or "slice".
    public var name: String
    public var grams: Double

    public init(name: String, grams: Double) {
        self.name = name
        self.grams = grams
    }
}

/// How much of a Food was eaten.
public enum Portion: Hashable, Sendable {
    // Later tickets add ounces and counts of a Measure.
    case grams(Double)

    public var grams: Double {
        switch self {
        case .grams(let grams): grams
        }
    }

    /// A weight a person could have eaten: finite and above zero.
    var isValidAmount: Bool {
        grams.isFinite && grams > 0
    }
}

extension Nutrition {
    func scaled(by factor: Double) -> Nutrition {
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
