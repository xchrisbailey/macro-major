import Bedrock
import SwiftUI

/// How much the Recipe makes: a number of servings, or the dish's weight once cooked.
struct RecipeYieldSection: View {
    @Binding var draft: RecipeDraft

    var body: some View {
        Section {
            Picker("Makes", selection: $draft.yieldKind) {
                Text("Servings").tag(RecipeDraft.YieldKind.servings)
                Text("Cooked weight").tag(RecipeDraft.YieldKind.cookedWeight)
            }
            .pickerStyle(.segmented)
            switch draft.yieldKind {
            case .servings:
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
            case .cookedWeight:
                NutrientField(title: "Cooked weight", unit: "g", value: $draft.cookedGrams)
            }
        } header: {
            Text("Makes")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            Group {
                switch draft.yieldKind {
                case .servings:
                    Text("Log it by the serving. Weights count the ingredients before cooking.")
                case .cookedWeight:
                    Text("Weigh the finished dish without its pot, then log it by weight.")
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
