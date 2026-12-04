import Bedrock
import MacroMajorKit
import SwiftUI

/// Changes a Log entry's Portion (or a Quick add's calories and Macros), Meal or Day, or
/// deletes it.
struct EditLogEntryForm: View {
    let entry: LogEntry
    let logbook: Logbook
    let search: FoodSearch

    @State private var units: [PortionUnit]
    @State private var unit: PortionUnit
    @State private var amount: Double?
    /// A Quick add's calories and Macros; unused for an entry with a Food.
    @State private var quickAdd: QuickAddDraft
    @State private var meal: Meal
    @State private var date: Date
    @State private var isConfirmingDelete = false
    @State private var saveErrorMessage: String?
    @FocusState private var isAmountFocused: Bool
    @FocusState private var isCaloriesFocused: Bool
    @Environment(\.dismiss) private var dismiss

    init(entry: LogEntry, logbook: Logbook, search: FoodSearch) {
        self.entry = entry
        self.logbook = logbook
        self.search = search
        let unit = entry.portion?.unit ?? .grams
        _units = State(initialValue: Self.units(including: unit, from: [.grams, .ounces]))
        _unit = State(initialValue: unit)
        _amount = State(initialValue: entry.portion?.amount)
        _quickAdd = State(initialValue: QuickAddDraft(entry.nutrition.macros))
        _meal = State(initialValue: entry.meal)
        _date = State(initialValue: entry.day.startDate(in: logbook.calendar))
    }

    /// The Portion in the fields, `nil` while it isn't an amount anyone could have eaten.
    private var portion: Portion? {
        guard let amount, amount.isFinite, amount > 0 else { return nil }
        return unit.portion(amount)
    }

    /// A Food entry needs a Portion; a Quick add needs some calories or Macros.
    private var canSave: Bool {
        entry.isQuickAdd ? quickAdd.macros != .zero : portion != nil
    }

    /// `units` with `unit` in it, so the entry's own Measure stays pickable even if the Food
    /// no longer lists it.
    private static func units(including unit: PortionUnit, from units: [PortionUnit]) -> [PortionUnit] {
        units.contains(unit) ? units : units + [unit]
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(entry.name ?? String(localized: "Quick add"))
                        .bedrockType(.title3)
                        .foregroundStyle(Colors.text)
                    if entry.portion != nil {
                        PortionFields(units: units, unit: $unit, amount: $amount, isAmountFocused: $isAmountFocused)
                    }
                    Picker("Meal", selection: $meal) {
                        ForEach(Meal.allCases) { meal in
                            Text(meal.title).tag(meal)
                        }
                    }
                    DatePicker("Day", selection: $date, displayedComponents: .date)
                }
                .bedrockType(.body)
                .listRowBackground(Colors.bgSurface)

                if let food = entry.food {
                    PortionNutritionSection(
                        nutrition: portion.flatMap(entry.nutrition(for:)) ?? Nutrition(macros: .zero),
                        per100Grams: entry.nutrition(for: .grams(100))?.macros.calories ?? 0,
                        source: food.source
                    )
                } else {
                    QuickAddNutritionSection(draft: $quickAdd, isCaloriesFocused: $isCaloriesFocused)
                }

                Section {
                    Button("Delete Log entry", systemImage: "trash", role: .destructive, action: confirmDelete)
                        .confirmationDialog("Delete this Log entry?", isPresented: $isConfirmingDelete) {
                            Button("Delete Log entry", role: .destructive, action: delete)
                        }
                }
                .listRowBackground(Colors.bgSurface)
            }
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
            .navigationTitle("Edit Log entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark", role: .cancel, action: cancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", systemImage: "checkmark", role: .confirm, action: save)
                        .disabled(!canSave)
                }
            }
            .alert("Can't save this Log entry", item: $saveErrorMessage) { _ in
            } message: { message in
                Text(message)
            }
            .onChange(of: unit, unitChanged)
            .task { await loadFoodUnits() }
        }
    }

    /// Converts the amount so switching units keeps the same weight: 150 g becomes 5.29 oz.
    private func unitChanged(from oldUnit: PortionUnit, to newUnit: PortionUnit) {
        guard let amount, amount.isFinite, amount > 0 else { return }
        let gramsPerUnit = newUnit.portion(1).grams
        guard gramsPerUnit > 0 else { return }
        self.amount = (oldUnit.portion(amount).grams / gramsPerUnit * 100).rounded() / 100
    }

    /// Offers the Food's current Measures too, when the Food can still be found.
    private func loadFoodUnits() async {
        guard entry.portion != nil, let food = try? await search.currentFood(for: entry) else { return }
        units = Self.units(including: unit, from: food.portionUnits)
    }

    private func cancel() {
        dismiss()
    }

    private func confirmDelete() {
        isConfirmingDelete = true
    }

    private func save() {
        do {
            // Only a changed Portion is passed on, so moving an entry never rescales its
            // nutrition through a rounded field value.
            let changedPortion = portion == entry.portion ? nil : portion
            let changedMacros = !entry.isQuickAdd || quickAdd.macros == entry.nutrition.macros ? nil : quickAdd.macros
            try logbook.updateLogEntry(
                entry.id,
                portion: changedPortion,
                macros: changedMacros,
                meal: meal,
                day: Day(date, calendar: logbook.calendar)
            )
            dismiss()
        } catch LogbookError.invalidPortion {
            saveErrorMessage = String(localized: "Enter an amount above zero.")
        } catch LogbookError.invalidQuickAdd {
            saveErrorMessage = String(localized: "Enter calories or Macros of zero or more.")
        } catch LogbookError.logEntryNotFound {
            saveErrorMessage = String(localized: "This Log entry was deleted in another window.")
        } catch {
            saveErrorMessage = error.localizedDescription
        }
    }

    private func delete() {
        do {
            try logbook.deleteLogEntry(id: entry.id)
            dismiss()
        } catch {
            saveErrorMessage = error.localizedDescription
        }
    }
}

#Preview("Light") {
    let logbook = Logbook.preview()
    let entry = (try? logbook.summary(for: logbook.today))?.entries(in: .snacks).first
    if let entry {
        EditLogEntryForm(entry: entry, logbook: logbook, search: .preview(logbook: logbook))
            .tint(Colors.primary)
            .bedrockFontSet(.katagami)
    }
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    let entry = (try? logbook.summary(for: logbook.today))?.entries(in: .lunch).first
    if let entry {
        EditLogEntryForm(entry: entry, logbook: logbook, search: .preview(logbook: logbook))
            .tint(Colors.primary)
            .bedrockFontSet(.katagami)
            .preferredColorScheme(.dark)
    }
}
