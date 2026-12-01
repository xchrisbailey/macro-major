import Bedrock
import MacroMajorKit
import SwiftUI

/// How much of a Food goes into the Recipe, in grams, ounces or one of its Measures, with
/// that Portion's nutrition.
struct IngredientPortionForm: View {
    let food: Food
    let confirmTitle: LocalizedStringResource
    let onConfirm: (Portion) -> Void

    @State private var unit: PortionUnit
    @State private var amount: Double?
    @FocusState private var isAmountFocused: Bool

    /// Starts at `portion` when changing an ingredient, otherwise at the Food's usual unit.
    init(food: Food, portion: Portion? = nil, confirmTitle: LocalizedStringResource, onConfirm: @escaping (Portion) -> Void) {
        self.food = food
        self.confirmTitle = confirmTitle
        self.onConfirm = onConfirm
        let unit = portion?.unit ?? PortionUnit.starting(for: food)
        _unit = State(initialValue: unit)
        _amount = State(initialValue: portion?.amount ?? unit.defaultAmount)
    }

    private var portion: Portion? {
        guard let amount, amount.isFinite, amount > 0 else { return nil }
        return unit.portion(amount)
    }

    var body: some View {
        Form {
            Section {
                Text(food.name)
                    .bedrockType(.title3)
                    .foregroundStyle(Colors.text)
                PortionFields(units: food.portionUnits, unit: $unit, amount: $amount, isAmountFocused: $isAmountFocused)
            }
            .listRowBackground(Colors.bgSurface)

            PortionNutritionSection(
                nutrition: food.nutrition(for: portion ?? .grams(0)),
                per100Grams: food.nutritionPer100Grams.macros.calories,
                source: food.source
            )
        }
        .bedrockType(.body)
        .scrollContentBackground(.hidden)
        .background(Colors.bg)
        .navigationTitle("Ingredient")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(confirmTitle, systemImage: "checkmark", role: .confirm, action: confirm)
                    .disabled(portion == nil)
            }
        }
        .onChange(of: unit, unitChanged)
        .onAppear(perform: focusAmount)
    }

    private func focusAmount() {
        isAmountFocused = true
    }

    /// Keeps an amount the user typed and replaces only the old unit's starting amount.
    private func unitChanged(from oldUnit: PortionUnit, to newUnit: PortionUnit) {
        if amount == oldUnit.defaultAmount {
            amount = newUnit.defaultAmount
        }
    }

    private func confirm() {
        guard let portion else { return }
        onConfirm(portion)
    }
}

#Preview("Light") {
    NavigationStack {
        IngredientPortionForm(food: .previewOats, confirmTitle: "Add", onConfirm: { _ in })
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    NavigationStack {
        IngredientPortionForm(food: .previewHummus, portion: .grams(250), confirmTitle: "Done", onConfirm: { _ in })
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
