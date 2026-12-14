import Bedrock
import MacroMajorKit
import SwiftUI

/// The nutrition a Log link will log once its servings are applied, updated as the user
/// changes the servings or the per-serving values above it.
struct LogLinkTotalSection: View {
    let nutrition: Nutrition

    var body: some View {
        Section {
            NutritionValueRow(title: "Calories", value: Text(nutrition.macros.calories.kilocalories, format: .kilocalories))
            NutritionValueRow(title: "Protein", value: Text(nutrition.macros.protein.grams, format: .grams))
            NutritionValueRow(title: "Carbs", value: Text(nutrition.macros.carbs.grams, format: .grams))
            NutritionValueRow(title: "Fat", value: Text(nutrition.macros.fat.grams, format: .grams))
            if let fiber = nutrition.fiber {
                NutritionValueRow(title: "Fiber", value: Text(fiber.grams, format: .grams))
            }
            if let sugar = nutrition.sugar {
                NutritionValueRow(title: "Sugar", value: Text(sugar.grams, format: .grams))
            }
            if let saturatedFat = nutrition.saturatedFat {
                NutritionValueRow(title: "Saturated fat", value: Text(saturatedFat.grams, format: .grams))
            }
            if let sodium = nutrition.sodium {
                NutritionValueRow(title: "Sodium", value: Text(sodium.milligrams, format: .milligrams))
            }
        } header: {
            Text("Total")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            Text("This is what will be logged.")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }
}

#Preview("Light") {
    Form {
        LogLinkTotalSection(nutrition: LogLink.previewShakshuka.nutrition.scaled(by: 1.5))
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    Form {
        LogLinkTotalSection(nutrition: LogLink.previewPartialLink.nutrition.scaled(by: 2))
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
