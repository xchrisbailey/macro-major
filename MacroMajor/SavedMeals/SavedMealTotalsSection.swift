import Bedrock
import MacroMajorKit
import SwiftUI

/// The calories and Macros of a Saved meal's items together.
struct SavedMealTotalsSection: View {
    let totals: Macros

    var body: some View {
        Section {
            NutritionValueRow(title: "Calories", value: Text(totals.calories.kilocalories, format: .kilocalories))
            NutritionValueRow(title: "Protein", value: Text(totals.protein.grams, format: .grams))
            NutritionValueRow(title: "Carbs", value: Text(totals.carbs.grams, format: .grams))
            NutritionValueRow(title: "Fat", value: Text(totals.fat.grams, format: .grams))
        } header: {
            Text("Total")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }
}

#Preview("Light") {
    Form {
        SavedMealTotalsSection(totals: SavedMeal.previewBreakfast.totals)
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    Form {
        SavedMealTotalsSection(totals: SavedMeal.previewBreakfast.totals)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
