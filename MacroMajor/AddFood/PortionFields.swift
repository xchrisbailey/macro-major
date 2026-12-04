import Bedrock
import MacroMajorKit
import SwiftUI

/// The amount and unit of a Portion, plus its weight when the unit isn't grams.
struct PortionFields: View {
    let units: [PortionUnit]
    @Binding var unit: PortionUnit
    @Binding var amount: Double?
    var isAmountFocused: FocusState<Bool>.Binding

    private var grams: Double {
        guard let amount, amount.isFinite, amount > 0 else { return 0 }
        return unit.portion(amount).grams
    }

    var body: some View {
        LabeledContent {
            TextField("Amount", value: $amount, format: .number, prompt: Text(verbatim: "0"))
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .bedrockType(.body.numeric)
                .focused(isAmountFocused)
        } label: {
            Text("Amount")
                .bedrockType(.body)
                .foregroundStyle(Colors.text)
        }
        Picker("Unit", selection: $unit) {
            ForEach(units, id: \.self) { unit in
                Text(unit.title).tag(unit)
            }
        }
        if unit != .grams {
            NutritionValueRow(title: "Weight", value: Text(grams.grams, format: .grams))
        }
    }
}

#Preview("Light") {
    @Previewable @State var unit = Food.previewHummus.portionUnits.last ?? .grams
    @Previewable @State var amount: Double? = 2.5
    @Previewable @FocusState var isFocused: Bool
    Form {
        PortionFields(units: Food.previewHummus.portionUnits, unit: $unit, amount: $amount, isAmountFocused: $isFocused)
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    @Previewable @State var unit = PortionUnit.ounces
    @Previewable @State var amount: Double? = 4
    @Previewable @FocusState var isFocused: Bool
    Form {
        PortionFields(units: Food.previewBanana.portionUnits, unit: $unit, amount: $amount, isAmountFocused: $isFocused)
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
