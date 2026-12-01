import Bedrock
import MacroMajorKit
import SwiftUI

/// An ingredient's name, Portion and calories.
struct IngredientRow: View {
    let ingredient: RecipeIngredient

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text(ingredient.name)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
                Text(ingredient.portion, format: .portion)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            Spacer(minLength: Space.s2)
            Text(ingredient.nutrition.macros.calories.kilocalories, format: .kilocalories)
                .bedrockType(.body.numeric)
                .foregroundStyle(Colors.text)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("Light") {
    List {
        ForEach(Recipe.previewOvernightOats.ingredients, id: \.name) { ingredient in
            IngredientRow(ingredient: ingredient)
        }
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    List {
        ForEach(Recipe.previewHummusBake.ingredients, id: \.name) { ingredient in
            IngredientRow(ingredient: ingredient)
        }
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
