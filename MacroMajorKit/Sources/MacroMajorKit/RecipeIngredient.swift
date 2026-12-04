import Foundation

/// One Food at one Portion in a Recipe, keeping the nutrition it had when it was added, the
/// way a Log entry does (ADR 0003). The Recipe stays complete when the Food is edited,
/// deleted or its database isn't available.
public struct RecipeIngredient: Hashable, Sendable {
    public var food: FoodReference
    public var name: String
    public var portion: Portion
    /// The nutrition in `portion`.
    public var nutrition: Nutrition

    public init(food: Food, portion: Portion) {
        self.init(food: food.reference, name: food.name, portion: portion, nutrition: food.nutrition(for: portion))
    }

    public init(food: FoodReference, name: String, portion: Portion, nutrition: Nutrition) {
        self.food = food
        self.name = name
        self.portion = portion
        self.nutrition = nutrition
    }

    /// The ingredient's Food rebuilt from what it kept, offering the Measure it was added in,
    /// so its Portion can be changed without the Food's database.
    public var keptFood: Food {
        var measures: [Measure] = []
        if case .measure(let measure, _) = portion {
            measures.append(measure)
        }
        return Food(
            reference: food,
            name: name,
            nutritionPer100Grams: nutrition.scaled(by: 100 / portion.grams),
            measures: measures
        )
    }
}
