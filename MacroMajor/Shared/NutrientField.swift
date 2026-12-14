import Bedrock
import SwiftUI

/// A labelled number field for calories or a Macro, with its unit after the number.
struct NutrientField: View {
    let title: LocalizedStringResource
    let unit: LocalizedStringResource
    @Binding var value: Double?
    /// Shown while empty; "Optional" for values that may stay unknown.
    var prompt = Text(verbatim: "0")
    /// Marks a value an incoming Log link left out and the user hasn't filled in yet, so the
    /// field stands out for review. Clears as soon as the field has a number.
    var isMissing = false

    var body: some View {
        LabeledContent {
            HStack(spacing: Space.s1) {
                TextField(title, value: $value, format: .number, prompt: prompt)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .bedrockType(.body.numeric)
                Text(unit)
                    .bedrockType(.callout)
                    .foregroundStyle(Colors.textMuted)
            }
        } label: {
            HStack(spacing: Space.s2) {
                Text(title)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
                if isMissing {
                    MissingValueBadge()
                }
            }
        }
    }
}

#Preview("Light") {
    @Previewable @State var calories: Double? = 650
    Form {
        NutrientField(title: "Calories", unit: "kcal", value: $calories)
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    @Previewable @State var protein: Double?
    Form {
        NutrientField(title: "Protein", unit: "g", value: $protein)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
