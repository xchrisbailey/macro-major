import Foundation
import MacroMajorKit

extension RecipeError {
    /// What to tell the user when a Recipe can't be saved or found.
    var message: String {
        switch self {
        case .blankName:
            String(localized: "Give the Recipe a name.")
        case .noIngredients:
            String(localized: "Add at least one ingredient.")
        case .invalidIngredient:
            String(localized: "Give each ingredient an amount above zero.")
        case .invalidYield:
            String(localized: "Enter servings, a cooked weight or both, above zero.")
        case .notFound:
            String(localized: "This Recipe was deleted.")
        }
    }
}
