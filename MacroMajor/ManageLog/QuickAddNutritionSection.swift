import Bedrock
import MacroMajorKit
import SwiftUI

/// The calories and Macros a Quick add was logged with.
struct QuickAddNutritionSection: View {
    let macros: Macros

    var body: some View {
        Section {
            NutritionValueRow(title: "Calories", value: Text(macros.calories.kilocalories, format: .kilocalories))
            NutritionValueRow(title: "Protein", value: Text(macros.protein.grams, format: .grams))
            NutritionValueRow(title: "Carbs", value: Text(macros.carbs.grams, format: .grams))
            NutritionValueRow(title: "Fat", value: Text(macros.fat.grams, format: .grams))
        } header: {
            Text("Quick add")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }
}

#Preview("Light") {
    Form {
        QuickAddNutritionSection(macros: Macros(calories: 650, protein: 40, carbs: 55, fat: 28))
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    Form {
        QuickAddNutritionSection(macros: Macros(calories: 180, protein: 4, carbs: 22, fat: 9.5))
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
