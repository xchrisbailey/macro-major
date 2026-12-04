import Bedrock
import MacroMajorKit
import SwiftUI

/// The nutrition of the Portion being logged, with the Food's calories per 100 g and its source.
struct PortionNutritionSection: View {
    let nutrition: Nutrition
    let per100Grams: Double
    let source: FoodSource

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
            Text("This portion")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            Text(
                "\(per100Grams.kilocalories, format: .kilocalories) per 100 g. Data from \(source.title).",
                comment: "Nutrition footer under a portion; the first placeholder is calories per 100 g, the second is the data source name"
            )
            .bedrockType(.caption)
            .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }
}

#Preview("Light") {
    Form {
        PortionNutritionSection(nutrition: Food.previewHummus.nutrition(for: .grams(150)), per100Grams: 229, source: .generic)
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    Form {
        PortionNutritionSection(nutrition: Food.previewBanana.nutrition(for: .grams(118)), per100Grams: 97.5, source: .generic)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
