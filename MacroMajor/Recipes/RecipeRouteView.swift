import MacroMajorKit
import SwiftUI

/// The screen for each step of adding or changing an ingredient in the Recipe form.
struct RecipeRouteView: View {
    let route: RecipeRoute
    let search: FoodSearch
    let logbook: Logbook
    /// The Recipe being edited, which can't be its own ingredient.
    let recipe: FoodReference?
    let onAdd: (Food, Portion) -> Void
    let onChange: (IngredientDraft.ID, Portion) -> Void
    let onCustomFoodCreated: (Food) -> Void

    var body: some View {
        switch route {
        case .addIngredient:
            IngredientSearchView(search: search, logbook: logbook, recipe: recipe, onCustomFoodCreated: onCustomFoodCreated)
        case .newIngredient(let food):
            IngredientPortionForm(food: food, confirmTitle: "Add") { portion in
                onAdd(food, portion)
            }
        case .editIngredient(let draft):
            IngredientPortionForm(food: draft.ingredient.keptFood, portion: draft.ingredient.portion, confirmTitle: "Done") { portion in
                onChange(draft.id, portion)
            }
        }
    }
}
