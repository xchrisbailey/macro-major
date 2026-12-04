import Bedrock
import MacroMajorKit
import SwiftUI

/// A Food's name with its calories and Macros per 100 g.
struct FoodSearchRow: View {
    let food: Food

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Side by side normally; stacked at accessibility sizes so the name keeps the full width.
    private var layout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s1))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Space.s3))
    }

    private var macros: Macros { food.nutritionPer100Grams.macros }

    var body: some View {
        layout {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text(food.name)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
                Text(
                    "Protein \(macros.protein.grams, format: .grams) · Carbs \(macros.carbs.grams, format: .grams) · Fat \(macros.fat.grams, format: .grams)",
                    comment: "Macros per 100 g under a food's name; the placeholders are weights in grams"
                )
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
            }
            Spacer(minLength: Space.s2)
            VStack(alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .trailing, spacing: Space.s1) {
                Text(macros.calories.kilocalories, format: .kilocalories)
                    .bedrockType(.body.numeric)
                    .foregroundStyle(Colors.text)
                Text("per 100 g")
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            .fixedSize(horizontal: !dynamicTypeSize.isAccessibilitySize, vertical: false)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("Light") {
    List {
        FoodSearchRow(food: .previewHummus)
        FoodSearchRow(food: .previewBanana)
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    List {
        FoodSearchRow(food: .previewHummus)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}

#Preview("Accessibility size") {
    List {
        FoodSearchRow(food: .previewBanana)
    }
    .bedrockFontSet(.katagami)
    .dynamicTypeSize(.accessibility3)
}
