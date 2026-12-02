import Foundation
import MacroMajorKit

/// The Recipe form's fields while the user builds it: numbers stay empty until entered.
struct RecipeDraft: Equatable {
    var name: String
    var ingredients: [IngredientDraft] = []
    var servings: Double?
    /// Optional: when given, grams are grams of the cooked dish.
    var cookedGrams: Double?

    init(name: String = "") {
        self.name = name
    }

    init(_ recipe: Recipe) {
        name = recipe.name
        ingredients = recipe.ingredients.map { IngredientDraft(ingredient: $0) }
        servings = recipe.yield.servings
        cookedGrams = recipe.yield.cookedGrams
    }

    /// The yield in the fields, `nil` until servings or a cooked weight is entered and every
    /// number entered is above zero.
    var yield: RecipeYield? {
        let yield = RecipeYield(servings: servings, cookedGrams: cookedGrams)
        return yield.isValid ? yield : nil
    }

    /// The Recipe these fields describe, or `nil` while a name, an ingredient or the yield is
    /// missing.
    func recipe(id: UUID) -> Recipe? {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !ingredients.isEmpty,
              let yield
        else { return nil }
        return Recipe(id: id, name: name, ingredients: ingredients.map(\.ingredient), yield: yield)
    }
}
