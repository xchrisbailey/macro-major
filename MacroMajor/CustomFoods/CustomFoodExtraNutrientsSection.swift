import Bedrock
import SwiftUI

/// Fiber, sugar, saturated fat and sodium; each stays unknown when left empty.
struct CustomFoodExtraNutrientsSection: View {
    @Binding var draft: CustomFoodDraft

    var body: some View {
        Section {
            NutrientField(title: "Fiber", unit: "g", value: $draft.fiber, prompt: Text("Optional"))
            NutrientField(title: "Sugar", unit: "g", value: $draft.sugar, prompt: Text("Optional"))
            NutrientField(title: "Saturated fat", unit: "g", value: $draft.saturatedFat, prompt: Text("Optional"))
            NutrientField(title: "Sodium", unit: "mg", value: $draft.sodium, prompt: Text("Optional"))
        } header: {
            Text("More nutrients")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            Text("Leave a nutrient empty if the label doesn't list it.")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }
}

#Preview("Light") {
    @Previewable @State var draft = CustomFoodDraft(.previewProteinBar)
    Form {
        CustomFoodExtraNutrientsSection(draft: $draft)
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    @Previewable @State var draft = CustomFoodDraft(.previewSourdough)
    Form {
        CustomFoodExtraNutrientsSection(draft: $draft)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
