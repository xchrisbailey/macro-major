import Bedrock
import SwiftUI

/// A nutrient's name with its amount in aligned figures.
struct NutritionValueRow: View {
    let title: LocalizedStringResource
    let value: Text

    var body: some View {
        LabeledContent {
            value
                .bedrockType(.body.numeric)
                .foregroundStyle(Colors.text)
        } label: {
            Text(title)
                .bedrockType(.body)
                .foregroundStyle(Colors.text)
        }
    }
}

#Preview("Light") {
    Form {
        NutritionValueRow(title: "Protein", value: Text(11.0.grams, format: .grams))
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    Form {
        NutritionValueRow(title: "Calories", value: Text(343.5.kilocalories, format: .kilocalories))
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
