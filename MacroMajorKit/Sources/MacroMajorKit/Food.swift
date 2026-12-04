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
