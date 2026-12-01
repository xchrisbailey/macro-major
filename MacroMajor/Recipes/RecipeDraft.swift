import Foundation
import MacroMajorKit

/// The Recipe form's fields while the user builds it: numbers stay empty until entered.
struct RecipeDraft: Equatable {
    enum YieldKind: Hashable {
        case servings
        case cookedWeight
    }

    var name: String
    var ingredients: [IngredientDraft] = []
    var yieldKind = YieldKind.servings
    var servings: Double?
    var cookedGrams: Double?

    init(name: String = "") {
        self.name = name
    }

    init(_ recipe: Recipe) {
        name = recipe.name
        ingredients = recipe.ingredients.map { IngredientDraft(ingredient: $0) }
        switch recipe.yield {
        case .servings(let servings):
            yieldKind = .servings
            self.servings = servings
        case .cookedWeight(let grams):
            yieldKind = .cookedWeight
            cookedGrams = grams
        }
    }

    /// The yield in the fields, `nil` until its number is above zero.
    var yield: RecipeYield? {
        switch yieldKind {
        case .servings:
            guard let servings, servings.isFinite, servings > 0 else { return nil }
            return .servings(servings)
        case .cookedWeight:
            guard let cookedGrams, cookedGrams.isFinite, cookedGrams > 0 else { return nil }
            return .cookedWeight(grams: cookedGrams)
        }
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
