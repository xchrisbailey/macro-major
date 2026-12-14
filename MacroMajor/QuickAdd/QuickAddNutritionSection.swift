import Bedrock
import MacroMajorKit
import SwiftUI

/// The calories and Macros of a Quick add, typed in when adding it and editable afterwards.
struct QuickAddNutritionSection: View {
    @Binding var draft: QuickAddDraft
    let isCaloriesFocused: FocusState<Bool>.Binding

    var body: some View {
        Section {
            MacroFields(draft: $draft, isCaloriesFocused: isCaloriesFocused)
        } header: {
            Text("Quick add")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }
}

#Preview("Light") {
    @Previewable @State var draft = QuickAddDraft(Macros(calories: 650, protein: 40, carbs: 55, fat: 28))
    @Previewable @FocusState var isCaloriesFocused: Bool
    Form {
        QuickAddNutritionSection(draft: $draft, isCaloriesFocused: $isCaloriesFocused)
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    @Previewable @State var draft = QuickAddDraft()
    @Previewable @FocusState var isCaloriesFocused: Bool
    Form {
        QuickAddNutritionSection(draft: $draft, isCaloriesFocused: $isCaloriesFocused)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
