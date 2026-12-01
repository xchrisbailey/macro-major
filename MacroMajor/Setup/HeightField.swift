import Bedrock
import MacroMajorKit
import SwiftUI

/// Height in centimetres, or in feet and inches.
struct HeightField: View {
    @Binding var draft: SetupDraft

    var body: some View {
        switch draft.units {
        case .metric:
            NutrientField(title: "Height", unit: "cm", value: $draft.heightCentimeters)
        case .imperial:
            LabeledContent {
                HStack(spacing: Space.s4) {
                    NumberInput(title: "Feet", unit: "ft", value: $draft.heightFeet)
                    NumberInput(title: "Inches", unit: "in", value: $draft.heightInches)
                }
            } label: {
                Text("Height")
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
            }
        }
    }
}

#Preview("Light") {
    @Previewable @State var draft = SetupDraft(units: .metric)
    Form {
        HeightField(draft: $draft)
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    @Previewable @State var draft = SetupDraft(units: .imperial)
    Form {
        HeightField(draft: $draft)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
