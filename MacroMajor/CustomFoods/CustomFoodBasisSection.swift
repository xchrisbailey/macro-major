import Bedrock
import SwiftUI

/// Whether the typed values are for one serving or 100 g, and the serving's name and weight.
struct CustomFoodBasisSection: View {
    @Binding var draft: CustomFoodDraft

    var body: some View {
        Section {
            Picker("Values are for", selection: $draft.basis) {
                Text("One serving").tag(CustomFoodDraft.Basis.serving)
                Text("100 g").tag(CustomFoodDraft.Basis.per100Grams)
            }
            .pickerStyle(.segmented)
            if draft.basis == .serving {
                LabeledContent {
                    TextField("Serving name", text: $draft.servingName, prompt: Text(CustomFoodDraft.defaultServingName))
                        .textInputAutocapitalization(.never)
                        .multilineTextAlignment(.trailing)
                } label: {
                    Text("Serving")
                        .foregroundStyle(Colors.text)
                }
                NutrientField(title: "Serving weight", unit: "g", value: $draft.servingGrams)
            }
        } header: {
            Text("Values are for")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            if draft.basis == .serving {
                Text("Copy the serving from the label, such as 1 bar (60 g).")
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
        }
        .listRowBackground(Colors.bgSurface)
    }
}

#Preview("Light") {
    @Previewable @State var draft = CustomFoodDraft(.previewProteinBar)
    Form {
        CustomFoodBasisSection(draft: $draft)
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    @Previewable @State var draft = CustomFoodDraft(.previewSourdough)
    Form {
        CustomFoodBasisSection(draft: $draft)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
