import Bedrock
import MacroMajorKit
import SwiftUI

/// The calories and Macros as typed, shared by Quick add and the Log link sheet so the two
/// stay in step; a value a Log link left out stands out until it has a number.
struct MacroFields: View {
    @Binding var draft: QuickAddDraft
    /// Macros an incoming Log link left out, whose empty fields point that out for review.
    var missingNutrients: Set<LogLink.Nutrient> = []
    /// Set by screens that open on the Calories field.
    var isCaloriesFocused: FocusState<Bool>.Binding?

    var body: some View {
        NutrientField(title: "Calories", unit: "kcal", value: $draft.calories, isMissing: isMissing(.calories))
            .focusedWhenPresent(isCaloriesFocused)
        NutrientField(title: "Protein", unit: "g", value: $draft.protein, isMissing: isMissing(.protein))
        NutrientField(title: "Carbs", unit: "g", value: $draft.carbs, isMissing: isMissing(.carbs))
        NutrientField(title: "Fat", unit: "g", value: $draft.fat, isMissing: isMissing(.fat))
    }

    /// A Macro the link left out and the user hasn't typed yet; it stops standing out as
    /// soon as the field has a number.
    private func isMissing(_ nutrient: LogLink.Nutrient) -> Bool {
        guard missingNutrients.contains(nutrient) else { return false }
        return switch nutrient {
        case .calories: draft.calories == nil
        case .protein: draft.protein == nil
        case .carbs: draft.carbs == nil
        case .fat: draft.fat == nil
        case .fiber, .sugar, .sodium, .saturatedFat: false
        }
    }
}

private extension View {
    /// Focuses the field for the screens that open on it; the Log link sheet starts elsewhere.
    @ViewBuilder func focusedWhenPresent(_ binding: FocusState<Bool>.Binding?) -> some View {
        if let binding {
            focused(binding)
        } else {
            self
        }
    }
}

#Preview("Light") {
    @Previewable @State var draft = QuickAddDraft(Macros(calories: 650, protein: 40, carbs: 55, fat: 28))
    Form {
        MacroFields(draft: $draft)
    }
    .bedrockFontSet(.katagami)
}

#Preview("Missing macros") {
    @Previewable @State var draft = QuickAddDraft(Macros(calories: 650, protein: 0, carbs: 0, fat: 0))
    Form {
        MacroFields(draft: $draft, missingNutrients: [.protein, .carbs, .fat])
    }
    .bedrockFontSet(.katagami)
}
