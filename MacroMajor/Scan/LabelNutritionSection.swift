import Bedrock
import MacroMajorKit
import SwiftUI

/// A label's nutrition for one amount, such as one serving or 100 g.
struct LabelNutritionSection<Footer: View>: View {
    let title: Text
    let nutrition: Nutrition
    @ViewBuilder var footer: Footer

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
            title
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            footer
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }
}

extension LabelNutritionSection where Footer == EmptyView {
    init(title: Text, nutrition: Nutrition) {
        self.init(title: title, nutrition: nutrition) { EmptyView() }
    }
}

#Preview("Light") {
    Form {
        LabelNutritionSection(title: Text("Per 100 g"), nutrition: Food.previewHummus.nutritionPer100Grams)
    }
    .scrollContentBackground(.hidden)
    .background(Colors.bg)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    Form {
        LabelNutritionSection(title: Text("Per serving"), nutrition: Food.previewBanana.nutritionPer100Grams) {
            Text("Data from Open Food Facts.")
        }
    }
    .scrollContentBackground(.hidden)
    .background(Colors.bg)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
