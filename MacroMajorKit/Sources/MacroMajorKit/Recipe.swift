import Foundation

/// A Food built from ingredient Foods and a yield: its nutrition is the ingredients' sum,
/// divided into servings and spread over the cooked weight when the dish was weighed.
public struct Recipe: Identifiable, Hashable, Sendable {
    public let id: UUID
    public var name: String
    public var ingredients: [RecipeIngredient]
    public var yield: RecipeYield

    public init(id: UUID = UUID(), name: String, ingredients: [RecipeIngredient], yield: RecipeYield) {
        self.id = id
        self.name = name
        self.ingredients = ingredients
        self.yield = yield
    }

    public var reference: FoodReference {
        FoodReference(source: .recipe, identifier: id.uuidString.lowercased())
    }

    /// The whole dish: every ingredient's nutrition added up.
    public var nutrition: Nutrition {
        ingredients.map(\.nutrition).reduce(Nutrition(macros: .zero), +)
    }

    /// The ingredients' weight as measured before cooking.
    public var ingredientGrams: Double {
        ingredients.reduce(0) { $0 + $1.portion.grams }
    }

    /// The weight the yield spreads the nutrition over: the cooked weight when the user
    /// weighed the dish, otherwise the ingredients' own weight.
    public var dishGrams: Double {
        yield.cookedGrams ?? ingredientGrams
    }

    /// The Recipe as something to search and log, by weight of the dish and, when it was
    /// made into servings, by the serving.
    public var food: Food {
        var measures: [Measure] = []
        if let servings = yield.servings {
            measures.append(Measure(name: Self.servingName, grams: dishGrams / servings))
        }
        return Food(
            reference: reference,
            name: name,
            nutritionPer100Grams: nutrition.scaled(by: 100 / dishGrams),
            measures: measures
        )
    }

    /// The Measure name a Recipe's serving is stored and logged under.
    public static let servingName = "serving"
}

extension Recipe {
    /// The Recipe with its name trimmed, or the reason it can't be saved.
    func validated() throws -> Recipe {
        var recipe = self
        recipe.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !recipe.name.isEmpty else { throw RecipeError.blankName }
        guard !ingredients.isEmpty else { throw RecipeError.noIngredients }
        guard ingredients.allSatisfy({ $0.portion.isValidAmount && $0.nutrition.isValidAmount }) else {
            throw RecipeError.invalidIngredient
        }
        guard yield.isValid else { throw RecipeError.invalidYield }
        return recipe
    }
}

extension Nutrition {
    /// Adds Macros; an extra nutrient is the sum of the values known, and unknown only when
    /// neither side knows it, so one ingredient without a fiber value doesn't hide the rest.
    static func + (lhs: Nutrition, rhs: Nutrition) -> Nutrition {
        func add(_ a: Double?, _ b: Double?) -> Double? {
            switch (a, b) {
            case (nil, nil): nil
            default: (a ?? 0) + (b ?? 0)
            }
        }
        return Nutrition(
            macros: lhs.macros + rhs.macros,
            fiber: add(lhs.fiber, rhs.fiber),
            sugar: add(lhs.sugar, rhs.sugar),
            sodium: add(lhs.sodium, rhs.sodium),
            saturatedFat: add(lhs.saturatedFat, rhs.saturatedFat)
        )
    }
}
