import Bedrock
import MacroMajorKit
import SwiftUI

/// The Portion screen: logs an amount of a Food in grams, ounces or one of its Measures,
/// showing the Portion's nutrition as the amount or unit changes.
struct LogFoodForm: View {
    let food: Food
    let logbook: Logbook
    let day: Day
    let onLogged: () -> Void

    @State private var meal: Meal
    @State private var unit = PortionUnit.grams
    @State private var amount: Double? = PortionUnit.grams.defaultAmount
    @State private var saveErrorMessage: String?
    @FocusState private var isAmountFocused: Bool

    init(food: Food, logbook: Logbook, day: Day, meal: Meal, onLogged: @escaping () -> Void) {
        self.food = food
        self.logbook = logbook
        self.day = day
        self.onLogged = onLogged
        _meal = State(initialValue: meal)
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
                PortionFields(
                    units: food.portionUnits,
                    unit: $unit,
                    amount: $amount,
                    isAmountFocused: $isAmountFocused
                )
                Picker("Meal", selection: $meal) {
                    ForEach(Meal.allCases) { meal in
                        Text(meal.title).tag(meal)
                    }
                }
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
        .navigationTitle("Log food")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Add", systemImage: "checkmark", role: .confirm, action: add)
                    .disabled(portion == nil)
            }
        }
        .alert("Can't log this", item: $saveErrorMessage) { _ in
        } message: { message in
            Text(message)
        }
        .onChange(of: unit, unitChanged)
        .onAppear {
            isAmountFocused = true
            #if DEBUG
            applyDebugPortion()
            #endif
        }
    }

    /// Keeps an amount the user typed and replaces only the old unit's starting amount, so
    /// switching from 100 g to cups doesn't mean 100 cups.
    private func unitChanged(from oldUnit: PortionUnit, to newUnit: PortionUnit) {
        if amount == oldUnit.defaultAmount {
            amount = newUnit.defaultAmount
        }
    }

    #if DEBUG
    private func applyDebugPortion() {
        let units = food.portionUnits
        if let index = DebugLaunchOptions.portionUnitIndex, units.indices.contains(index) {
            unit = units[index]
            amount = unit.defaultAmount
        }
        if let debugAmount = DebugLaunchOptions.portionAmount {
            amount = debugAmount
        }
    }
    #endif

    private func add() {
        guard let portion else { return }
        do {
            try logbook.log(food, portion: portion, to: meal, on: day)
            onLogged()
        } catch LogbookError.invalidPortion {
            saveErrorMessage = String(localized: "Enter an amount above zero.")
        } catch {
            saveErrorMessage = error.localizedDescription
        }
    }
}

#Preview("Light") {
    let logbook = Logbook.preview()
    NavigationStack {
        LogFoodForm(food: .previewHummus, logbook: logbook, day: logbook.today, meal: .lunch, onLogged: {})
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    NavigationStack {
        LogFoodForm(food: .previewBanana, logbook: logbook, day: logbook.today, meal: .breakfast, onLogged: {})
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
