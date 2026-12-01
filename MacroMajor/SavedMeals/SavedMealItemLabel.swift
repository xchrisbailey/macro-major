import Bedrock
import MacroMajorKit
import SwiftUI

/// A Saved meal item's name, Portion, Macros and calories.
struct SavedMealItemLabel: View {
    let item: SavedMeal.Item

    private var macros: Macros { item.nutrition.macros }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text(item.name ?? String(localized: "Quick add"))
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
                Group {
                    if let portion = item.portion {
                        Text("\(portion, format: .portion) · Protein \(macros.protein.grams, format: .grams) · Carbs \(macros.carbs.grams, format: .grams) · Fat \(macros.fat.grams, format: .grams)")
                    } else {
                        Text("Protein \(macros.protein.grams, format: .grams) · Carbs \(macros.carbs.grams, format: .grams) · Fat \(macros.fat.grams, format: .grams)")
                    }
                }
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
            }
            Spacer(minLength: Space.s2)
            Text(macros.calories.kilocalories, format: .kilocalories)
                .bedrockType(.body.numeric)
                .foregroundStyle(Colors.text)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("Light") {
    List {
        ForEach(SavedMeal.previewBreakfast.items) { item in
            SavedMealItemLabel(item: item)
        }
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    List {
        ForEach(SavedMeal.previewBreakfast.items) { item in
            SavedMealItemLabel(item: item)
        }
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
