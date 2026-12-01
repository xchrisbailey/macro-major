import Foundation
import MacroMajorKit

/// One ingredient row in the Recipe form. The id is made when the row is added, so rows keep
/// their identity while ingredients are edited, removed or repeated.
struct IngredientDraft: Identifiable, Hashable {
    let id = UUID()
    var ingredient: RecipeIngredient
}
