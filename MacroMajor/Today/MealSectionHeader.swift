import Bedrock
import MacroMajorKit
import SwiftUI

/// A Meal's name and, once something is logged, its calories; stacked when side by side won't fit.
struct MealSectionHeader: View {
    let meal: Meal
    let calories: Double?

    var body: some View {
        ViewThatFits(in: .horizontal) {
            // Fixed only in the row, so the stacked fallback can still wrap.
            HStack(alignment: .firstTextBaseline) {
                title.fixedSize()
                Spacer()
                total.fixedSize()
            }
            VStack(alignment: .leading, spacing: Space.s1) {
                title
                total
            }
        }
        .textCase(nil)
        .accessibilityElement(children: .combine)
    }

    private var title: some View {
        Text(meal.title)
            .bedrockType(.title3)
            .foregroundStyle(Colors.text)
    }

    @ContentBuilder
    private var total: some View {
        if let calories {
            Text(calories.kilocalories, format: .kilocalories)
                .bedrockType(.callout.numeric)
                .foregroundStyle(Colors.textMuted)
        }
    }
}

#Preview("Light") {
    List {
        Section {
            Text(verbatim: "Row")
        } header: {
            MealSectionHeader(meal: .breakfast, calories: 420)
        }
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    List {
        Section {
            Text(verbatim: "Row")
        } header: {
            MealSectionHeader(meal: .snacks, calories: nil)
        }
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
