import Bedrock
import MacroMajorKit
import SwiftUI

/// The Portion screen: logs an amount of a Food in grams, ounces or one of its Measures,
/// showing the Portion's nutrition as the amount or unit changes. A Custom food or Recipe can
/// be edited or deleted from here.
struct LogFoodForm: View {
    let logbook: Logbook
    /// Needed only to edit a Recipe; the scanner never opens one.
    let search: FoodSearch?
    let day: Day
    let onLogged: () -> Void

    /// The Food as shown; replaced when the user edits a Custom food or Recipe here.
    @State private var food: Food
    @State private var meal: Meal
    @State private var unit: PortionUnit
    @State private var amount: Double?
    @State private var editingCustomFood: CustomFood?
    @State private var editingRecipe: Recipe?
    @State private var saveErrorMessage: String?
    @FocusState private var isAmountFocused: Bool
    @Environment(\.dismiss) private var dismiss

    /// `startingUnit` overrides the unit the screen starts in, such as a scanned label's serving.
    init(
        food: Food,
        logbook: Logbook,
        search: FoodSearch? = nil,
        day: Day,
        meal: Meal,
        startingUnit: PortionUnit? = nil,
        onLogged: @escaping () -> Void
    ) {
        self.logbook = logbook
        self.search = search
        self.day = day
        self.onLogged = onLogged
        _food = State(initialValue: food)
        _meal = State(initialValue: meal)
        let unit = startingUnit ?? PortionUnit.starting(for: food)
        _unit = State(initialValue: unit)
        _amount = State(initialValue: unit.defaultAmount)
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
            if food.source == .custom {
                ToolbarItem(placement: .primaryAction) {
                    Button("Edit Custom food", systemImage: "pencil", action: editCustomFood)
                }
            }
            if food.source == .recipe, search != nil {
                ToolbarItem(placement: .primaryAction) {
                    Button("Edit Recipe", systemImage: "pencil", action: editRecipe)
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Add", systemImage: "checkmark", role: .confirm, action: add)
                    .disabled(portion == nil)
            }
        }
        .sheet(item: $editingCustomFood) { customFood in
            CustomFoodForm(logbook: logbook, editing: customFood, onSaved: customFoodSaved, onDeleted: foodDeleted)
        }
        .sheet(item: $editingRecipe) { recipe in
            if let search {
                RecipeForm(logbook: logbook, search: search, editing: recipe, onSaved: recipeSaved, onDeleted: foodDeleted)
            }
        }
        .alert("Can't log this", item: $saveErrorMessage) { _ in
        } message: { message in
            Text(message)
        }
        .onChange(of: unit, unitChanged)
        .onAppear(perform: startEditing)
    }

    /// Puts the cursor in the amount and, in debug builds, opens whichever form a launch
    /// argument asks for.
    private func startEditing() {
        isAmountFocused = true
        #if DEBUG
        applyDebugPortion()
        if DebugLaunchOptions.opensEditCustomFood, food.source == .custom {
            editCustomFood()
        }
        if DebugLaunchOptions.opensEditRecipe, food.source == .recipe {
            editRecipe()
        }
        #endif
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

    private func editCustomFood() {
        do {
            guard let customFood = try logbook.customFood(for: food.reference) else {
                saveErrorMessage = CustomFoodError.notFound.message
                return
            }
            editingCustomFood = customFood
        } catch {
            saveErrorMessage = error.localizedDescription
        }
    }

    private func editRecipe() {
        do {
            guard let recipe = try logbook.recipe(for: food.reference) else {
                saveErrorMessage = RecipeError.notFound.message
                return
            }
            editingRecipe = recipe
        } catch {
            saveErrorMessage = error.localizedDescription
        }
    }

    private func customFoodSaved(_ customFood: CustomFood) {
        show(customFood.food)
    }

    private func recipeSaved(_ recipe: Recipe) {
        show(recipe.food)
    }

    /// Shows the edited Food, keeping the Portion unless its Measure was removed or changed.
    private func show(_ edited: Food) {
        food = edited
        if !food.portionUnits.contains(unit) {
            unit = .starting(for: food)
            amount = unit.defaultAmount
        }
    }

    /// The Food no longer exists to log, so go back to search.
    private func foodDeleted() {
        dismiss()
    }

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
        LogFoodForm(food: .previewHummus, logbook: logbook, search: .preview(logbook: logbook), day: logbook.today, meal: .lunch, onLogged: {})
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Custom food, light") {
    let logbook = Logbook.preview()
    NavigationStack {
        LogFoodForm(food: CustomFood.previewProteinBar.food, logbook: logbook, search: .preview(logbook: logbook), day: logbook.today, meal: .snacks, onLogged: {})
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Recipe, dark") {
    let logbook = Logbook.preview()
    NavigationStack {
        LogFoodForm(food: Recipe.previewOvernightOats.food, logbook: logbook, search: .preview(logbook: logbook), day: logbook.today, meal: .breakfast, onLogged: {})
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    NavigationStack {
        LogFoodForm(food: .previewBanana, logbook: logbook, search: .preview(logbook: logbook), day: logbook.today, meal: .breakfast, onLogged: {})
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
