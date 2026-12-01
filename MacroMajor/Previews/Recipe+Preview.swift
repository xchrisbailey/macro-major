import MacroMajorKit

extension Recipe {
    /// A Recipe split into servings, with Generic and Custom food ingredients, for previews.
    static let previewOvernightOats = Recipe(
        name: "Overnight oats",
        ingredients: [
            RecipeIngredient(food: .previewOats, portion: .measure(Measure(name: "cup", grams: 81), count: 2)),
            RecipeIngredient(food: .previewBanana, portion: .measure(Measure(name: "medium (7\" to 7-7/8\" long)", grams: 118), count: 1)),
            RecipeIngredient(food: CustomFood.previewProteinBar.food, portion: .measure(Measure(name: "half bar", grams: 30), count: 1)),
        ],
        yield: .servings(3)
    )

    /// A Recipe weighed after cooking, for previews.
    static let previewHummusBake = Recipe(
        name: "Hummus and banana bake",
        ingredients: [
            RecipeIngredient(food: .previewHummus, portion: .grams(250)),
            RecipeIngredient(food: .previewBanana, portion: .grams(300)),
        ],
        yield: .cookedWeight(grams: 420)
    )
}
