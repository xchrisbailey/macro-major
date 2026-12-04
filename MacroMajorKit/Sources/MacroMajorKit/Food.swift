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

extension Food {
    /// The units this Food can be logged in: grams, ounces, then its Measures in USDA's order.
    public var portionUnits: [PortionUnit] {
        // USDA lists "oz" as a Measure on thousands of foods; it's the same as ounces.
        [.grams, .ounces] + measures
            .filter { $0.name.caseInsensitiveCompare("oz") != .orderedSame }
            .map(PortionUnit.measure)
    }

    /// The Measure a Portion of this Food is usually counted in, whoever found it: a Custom
    /// food's or Recipe's serving or first Measure, since the user described it that way, and
    /// the label's serving of a Branded food or Open Food Facts product. `nil` for Generic
    /// foods, and for a product that only knows its package size.
    public var servingMeasure: Measure? {
        switch source {
        case .custom, .recipe, .branded: measures.first
        case .openFoodFacts: measures.first { $0.name == OpenFoodFactsProduct.servingName }
        case .generic: nil
        }
    }
}

/// How much of a Food was eaten: a weight in grams or ounces, or a count of a Measure.
public enum Portion: Hashable, Sendable {
    case grams(Double)
    case ounces(Double)
    /// `count` of `measure`, such as 1.5 × "cup, chopped".
    case measure(Measure, count: Double)

    /// The international avoirdupois ounce.
    public static let gramsPerOunce = 28.349523125

    public var grams: Double {
        switch self {
        case .grams(let grams): grams
        case .ounces(let ounces): ounces * Self.gramsPerOunce
        case .measure(let measure, let count): measure.grams * count
        }
    }

    public var unit: PortionUnit {
        switch self {
        case .grams: .grams
        case .ounces: .ounces
        case .measure(let measure, _): .measure(measure)
        }
    }

    /// The number of the Portion's unit: grams, ounces or the Measure's count.
    public var amount: Double {
        switch self {
        case .grams(let amount), .ounces(let amount), .measure(_, let amount): amount
        }
    }

    /// An amount a person could have eaten: finite and above zero, in a unit that weighs something.
    var isValidAmount: Bool {
        amount.isFinite && amount > 0 && grams.isFinite && grams > 0
    }
}

/// The unit a Portion counts in.
public enum PortionUnit: Hashable, Sendable {
    case grams
    case ounces
    case measure(Measure)

    /// `amount` of this unit.
    public func portion(_ amount: Double) -> Portion {
        switch self {
        case .grams: .grams(amount)
        case .ounces: .ounces(amount)
        case .measure(let measure): .measure(measure, count: amount)
        }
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
