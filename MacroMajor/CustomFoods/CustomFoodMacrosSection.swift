import Bedrock
import SwiftUI

/// Calories and Macros as printed on the label; calories are required.
struct CustomFoodMacrosSection: View {
    @Binding var draft: CustomFoodDraft

    var body: some View {
        Section {
            NutrientField(title: "Calories", unit: "kcal", value: $draft.calories)
            NutrientField(title: "Protein", unit: "g", value: $draft.protein)
            NutrientField(title: "Carbs", unit: "g", value: $draft.carbs)
            NutrientField(title: "Fat", unit: "g", value: $draft.fat)
        } header: {
            Text("Calories and Macros")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }
}

#Preview("Light") {
    @Previewable @State var draft = CustomFoodDraft(.previewProteinBar)
    Form {
        CustomFoodMacrosSection(draft: $draft)
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    @Previewable @State var draft = CustomFoodDraft(name: "Lasagne")
    Form {
        CustomFoodMacrosSection(draft: $draft)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
