import Foundation

public enum RecipeError: Error, Hashable, Sendable {
    /// A Recipe needs a name.
    case blankName
    /// A Recipe needs at least one ingredient.
    case noIngredients
    /// Every ingredient needs a Portion above zero and nutrition of zero or more.
    case invalidIngredient
    /// A Recipe needs servings, a cooked weight or both, each above zero.
    case invalidYield
    /// No Recipe with that id, or it was deleted.
    case notFound
}
