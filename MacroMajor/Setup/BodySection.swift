import Bedrock
import MacroMajorKit
import SwiftUI

/// Age, height and weight, in the chosen units.
struct BodySection: View {
    @Binding var draft: SetupDraft

    var body: some View {
        Section {
            LabeledContent {
                HStack(spacing: Space.s1) {
                    TextField("Age", value: $draft.age, format: .number, prompt: Text(verbatim: "0"))
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .bedrockType(.body.numeric)
                    Text("years")
                        .bedrockType(.callout)
                        .foregroundStyle(Colors.textMuted)
                }
            } label: {
                Text("Age")
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
            }
            HeightField(draft: $draft)
            NutrientField(title: "Weight", unit: draft.units.bodyWeightSymbol, value: $draft.weight)
        } header: {
            Text("About you")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            Text("Your weight also becomes your first Weigh-in if you haven't logged one.")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }
}

#Preview("Light") {
    @Previewable @State var draft = SetupDraft(units: .metric)
    Form {
        BodySection(draft: $draft)
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    @Previewable @State var draft = SetupDraft(units: .imperial)
    Form {
        BodySection(draft: $draft)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
