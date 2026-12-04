import Bedrock
import SwiftUI

/// How much the Recipe makes: a number of servings, the dish's weight once cooked, or both.
struct RecipeYieldSection: View {
    @Binding var draft: RecipeDraft

    var body: some View {
        Section {
            LabeledContent {
                TextField("Servings", value: $draft.servings, format: .number, prompt: Text(verbatim: "0"))
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .bedrockType(.body.numeric)
            } label: {
                Text("Servings")
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
            }
            NutrientField(title: "Cooked weight", unit: "g", value: $draft.cookedGrams, prompt: Text("Optional"))
        } header: {
            Text("Makes")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            Group {
                if draft.cookedGrams == nil {
                    Text("Weights count the ingredients before cooking. Weigh the finished dish without its pot to log it by cooked weight.")
                } else {
                    Text("Weights are of the finished dish, so log what you scoop out.")
                }
            }
            .bedrockType(.caption)
            .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }
}

#Preview("Light") {
    @Previewable @State var draft = RecipeDraft(.previewOvernightOats)
    Form {
        RecipeYieldSection(draft: $draft)
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    @Previewable @State var draft = RecipeDraft(.previewHummusBake)
    Form {
        RecipeYieldSection(draft: $draft)
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
