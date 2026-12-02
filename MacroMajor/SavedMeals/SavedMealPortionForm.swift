import Bedrock
import MacroMajorKit
import SwiftUI

/// Picks the Portion of one Saved meal item: a Food being added, or an item being adjusted.
struct SavedMealPortionForm: View {
    let name: String
    let units: [PortionUnit]
    let source: FoodSource
    /// The nutrition of a Portion, or `nil` when it can't be worked out.
    let nutrition: (Portion) -> Nutrition?
    let actionTitle: LocalizedStringResource
    let onDone: (Portion) -> Void

    @State private var unit: PortionUnit
    @State private var amount: Double?
    @FocusState private var isAmountFocused: Bool

    /// Adds `food` to a Saved meal, starting where the Portion screen does: one serving when
    /// the Food has one, otherwise 100 g.
    init(food: Food, onAdd: @escaping (SavedMeal.Item) -> Void) {
        let unit = PortionUnit.starting(for: food)
        self.init(
            name: food.name,
            units: food.portionUnits,
            source: food.source,
            portion: unit.portion(unit.defaultAmount),
            nutrition: food.nutrition(for:),
            actionTitle: "Add",
            onDone: { onAdd(SavedMeal.Item(food: food, portion: $0)) }
        )
    }

    /// Changes `item`'s Portion, rescaling the nutrition it kept. Offers grams, ounces and
    /// the item's own Measure.
    init(item: SavedMeal.Item, onAdjust: @escaping (SavedMeal.Item) -> Void) {
        let weights: [PortionUnit] = [.grams, .ounces]
        let unit = item.portion?.unit ?? .grams
        self.init(
            name: item.name ?? String(localized: "Quick add"),
            units: weights.contains(unit) ? weights : weights + [unit],
            source: item.food?.source ?? .custom,
            portion: item.portion,
            nutrition: { item.adjusted(to: $0)?.nutrition },
            actionTitle: "Done",
            onDone: { portion in
                if let adjusted = item.adjusted(to: portion) {
                    onAdjust(adjusted)
                }
            }
        )
    }

    private init(
        name: String,
        units: [PortionUnit],
        source: FoodSource,
        portion: Portion?,
        nutrition: @escaping (Portion) -> Nutrition?,
        actionTitle: LocalizedStringResource,
        onDone: @escaping (Portion) -> Void
    ) {
        self.name = name
        self.units = units
        self.source = source
        self.nutrition = nutrition
        self.actionTitle = actionTitle
        self.onDone = onDone
        _unit = State(initialValue: portion?.unit ?? .grams)
        _amount = State(initialValue: portion?.amount)
    }

    private var portion: Portion? {
        guard let amount, amount.isFinite, amount > 0 else { return nil }
        return unit.portion(amount)
    }

    var body: some View {
        Form {
            Section {
                Text(name)
                    .bedrockType(.title3)
                    .foregroundStyle(Colors.text)
                PortionFields(units: units, unit: $unit, amount: $amount, isAmountFocused: $isAmountFocused)
            }
            .listRowBackground(Colors.bgSurface)

            PortionNutritionSection(
                nutrition: portion.flatMap(nutrition) ?? Nutrition(macros: .zero),
                per100Grams: nutrition(.grams(100))?.macros.calories ?? 0,
                source: source
            )
        }
        .bedrockType(.body)
        .scrollContentBackground(.hidden)
        .background(Colors.bg)
        .navigationTitle("Portion")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(actionTitle, systemImage: "checkmark", role: .confirm, action: done)
                    .disabled(portion == nil)
            }
        }
        .onChange(of: unit, unitChanged)
        .onAppear(perform: focusAmount)
    }

    private func focusAmount() {
        isAmountFocused = true
    }

    /// Replaces an untouched starting amount (100 g becomes 1 cup, not 100 cups); otherwise
    /// converts so the Portion keeps its weight.
    private func unitChanged(from oldUnit: PortionUnit, to newUnit: PortionUnit) {
        guard let amount, amount.isFinite, amount > 0, amount != oldUnit.defaultAmount else {
            amount = newUnit.defaultAmount
            return
        }
        let gramsPerUnit = newUnit.portion(1).grams
        guard gramsPerUnit > 0 else { return }
        self.amount = (oldUnit.portion(amount).grams / gramsPerUnit * 100).rounded() / 100
    }

    private func done() {
        guard let portion else { return }
        onDone(portion)
    }
}

#Preview("Light") {
    NavigationStack {
        SavedMealPortionForm(food: .previewHummus, onAdd: { _ in })
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    NavigationStack {
        if let item = SavedMeal.previewBreakfast.items.first {
            SavedMealPortionForm(item: item, onAdjust: { _ in })
        }
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
