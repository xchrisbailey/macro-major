import Bedrock
import MacroMajorKit
import SwiftUI

/// The Recipe's ingredients: tap one to change its Portion, swipe to remove it, or add more
/// from search.
struct RecipeIngredientsSection: View {
    @Binding var ingredients: [IngredientDraft]

    var body: some View {
        Section {
            ForEach(ingredients) { draft in
                NavigationLink(value: RecipeRoute.editIngredient(draft)) {
                    IngredientRow(ingredient: draft.ingredient)
                }
            }
            .onDelete(perform: deleteIngredients)
            NavigationLink(value: RecipeRoute.addIngredient) {
                Label("Add ingredient", systemImage: "plus")
            }
        } header: {
            Text("Ingredients")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            Text("Weigh ingredients before cooking. Each keeps the values it had when added.")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }

    private func deleteIngredients(at offsets: IndexSet) {
        ingredients.remove(atOffsets: offsets)
    }
}

#Preview("Light") {
    @Previewable @State var ingredients = RecipeDraft(.previewOvernightOats).ingredients
    NavigationStack {
        Form {
            RecipeIngredientsSection(ingredients: $ingredients)
        }
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    @Previewable @State var ingredients: [IngredientDraft] = []
    NavigationStack {
        Form {
            RecipeIngredientsSection(ingredients: $ingredients)
        }
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
