import Bedrock
import MacroMajorKit
import SwiftUI

/// Fixes one proposed Log entry before logging: another Food, another Portion or Meal, or
/// removing the item. The nutrition shown always comes from the matched Food.
struct ProposedEntryForm: View {
    @Binding var entry: ProposedLogEntry
    let onRemove: () -> Void

    @State private var unit: PortionUnit
    @State private var amount: Double?
    @FocusState private var isAmountFocused: Bool

    init(entry: Binding<ProposedLogEntry>, onRemove: @escaping () -> Void) {
        _entry = entry
        self.onRemove = onRemove
        let portion = entry.wrappedValue.portion
        _unit = State(initialValue: portion?.unit ?? .grams)
        _amount = State(initialValue: portion?.amount)
    }

    var body: some View {
        Form {
            Section {
                NavigationLink(value: TextLogRoute.chooseFood(entry.id)) {
                    LabeledContent("Food") {
                        if let food = entry.food {
                            Text(food.name)
                                .foregroundStyle(Colors.textMuted)
                        } else {
                            Label("No match", systemImage: "exclamationmark.triangle.fill")
                                .foregroundStyle(Colors.warningText)
                        }
                    }
                }
                if let food = entry.food {
                    PortionFields(units: food.portionUnits, unit: $unit, amount: $amount, isAmountFocused: $isAmountFocused)
                }
                Picker("Meal", selection: $entry.meal) {
                    ForEach(Meal.allCases) { meal in
                        Text(meal.title).tag(meal)
                    }
                }
            } header: {
                Text("You wrote “\(entry.item.written)”")
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            } footer: {
                if let hint {
                    Text(hint)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.warningText)
                }
            }
            .listRowBackground(Colors.bgSurface)

            if let food = entry.food, let nutrition = entry.nutrition {
                PortionNutritionSection(
                    nutrition: nutrition,
                    per100Grams: food.nutritionPer100Grams.macros.calories,
                    source: food.source
                )
            }

            Section {
                Button("Remove Item", systemImage: "trash", role: .destructive, action: onRemove)
            }
            .listRowBackground(Colors.bgSurface)
        }
        .bedrockType(.body)
        .scrollContentBackground(.hidden)
        .background(Colors.bg)
        .navigationTitle("Proposed Entry")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: unit) { updatePortion() }
        .onChange(of: amount) { updatePortion() }
        .onChange(of: entry.food) { showEntryPortion() }
    }

    /// Why the entry can't be logged yet, if it can't.
    private var hint: LocalizedStringResource? {
        if entry.food == nil {
            "Nothing matched “\(entry.item.name)”. Choose a food, or remove this item."
        } else if entry.portion == nil {
            "This food has no measure for “\(entry.item.written)”. Enter an amount in grams, ounces or one of its measures."
        } else {
            nil
        }
    }

    private func updatePortion() {
        guard let amount, amount.isFinite, amount > 0 else {
            entry.portion = nil
            return
        }
        entry.portion = unit.portion(amount)
    }

    /// Choosing another Food resolves the Portion again against its Measures; show that.
    private func showEntryPortion() {
        unit = entry.portion?.unit ?? .grams
        amount = entry.portion?.amount
    }
}

#Preview("Light") {
    @Previewable @State var entry = ProposedLogEntry.previews[0]
    NavigationStack {
        ProposedEntryForm(entry: $entry, onRemove: {})
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark, no Portion") {
    @Previewable @State var entry = ProposedLogEntry.previews[2]
    NavigationStack {
        ProposedEntryForm(entry: $entry, onRemove: {})
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}

#Preview("No match") {
    @Previewable @State var entry = ProposedLogEntry.previews[3]
    NavigationStack {
        ProposedEntryForm(entry: $entry, onRemove: {})
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}
