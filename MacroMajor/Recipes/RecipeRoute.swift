import MacroMajorKit

/// Screens pushed inside the Recipe form.
enum RecipeRoute: Hashable {
    /// Search for a Food to add.
    case addIngredient
    /// Choose the Portion of a Food found in search.
    case newIngredient(Food)
    /// Change the Portion of an ingredient already in the Recipe.
    case editIngredient(IngredientDraft)
}
