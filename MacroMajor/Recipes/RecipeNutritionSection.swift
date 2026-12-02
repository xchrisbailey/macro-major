import Bedrock
import MacroMajorKit
import SwiftUI

/// What one serving, or 100 g of the cooked dish, comes to, and the whole Recipe's calories.
struct RecipeNutritionSection: View {
    let recipe: Recipe

    private var portion: Portion {
        recipe.food.measures.first.map { .measure($0, count: 1) } ?? .grams(100)
    }

    private var nutrition: Nutrition {
        recipe.food.nutrition(for: portion)
    }

    var body: some View {
        Section {
            NutritionValueRow(title: "Calories", value: Text(nutrition.macros.calories.kilocalories, format: .kilocalories))
            NutritionValueRow(title: "Protein", value: Text(nutrition.macros.protein.grams, format: .grams))
            NutritionValueRow(title: "Carbs", value: Text(nutrition.macros.carbs.grams, format: .grams))
            NutritionValueRow(title: "Fat", value: Text(nutrition.macros.fat.grams, format: .grams))
        } header: {
            Group {
                if recipe.yield.servings != nil {
                    Text("Per serving")
                } else {
                    Text("Per 100 g cooked")
                }
            }
            .bedrockType(.caption)
            .foregroundStyle(Colors.textMuted)
        } footer: {
            Text("The whole Recipe is \(recipe.nutrition.macros.calories.kilocalories, format: .kilocalories) from \(recipe.ingredientGrams.grams, format: .grams) of ingredients.")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }
}

#Preview("Light") {
    Form {
        RecipeNutritionSection(recipe: .previewOvernightOats)
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    Form {
        RecipeNutritionSection(recipe: .previewHummusBake)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
