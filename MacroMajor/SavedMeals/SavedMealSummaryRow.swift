import Bedrock
import MacroMajorKit
import SwiftUI

/// A Saved meal's name, how many items it holds, its Macros and its calories.
struct SavedMealSummaryRow: View {
    let savedMeal: SavedMeal

    private var totals: Macros { savedMeal.totals }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text(savedMeal.name)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
                Text("^[\(savedMeal.items.count) item](inflect: true) · Protein \(totals.protein.grams, format: .grams) · Carbs \(totals.carbs.grams, format: .grams) · Fat \(totals.fat.grams, format: .grams)")
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            Spacer(minLength: Space.s2)
            Text(totals.calories.kilocalories, format: .kilocalories)
                .bedrockType(.body.numeric)
                .foregroundStyle(Colors.text)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("Light") {
    List {
        SavedMealSummaryRow(savedMeal: .previewBreakfast)
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    List {
        SavedMealSummaryRow(savedMeal: .previewBreakfast)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
