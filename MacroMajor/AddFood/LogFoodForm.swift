import Bedrock
import MacroMajorKit
import SwiftUI

/// Logs a weight in grams of a Food, showing the Portion's nutrition as the weight changes.
struct LogFoodForm: View {
    let food: Food
    let logbook: Logbook
    let day: Day
    let onLogged: () -> Void

    @State private var meal: Meal
    @State private var grams: Double? = 100
    @State private var saveErrorMessage: String?
    @FocusState private var isWeightFocused: Bool

    init(food: Food, logbook: Logbook, day: Day, meal: Meal, onLogged: @escaping () -> Void) {
        self.food = food
        self.logbook = logbook
        self.day = day
        self.onLogged = onLogged
        _meal = State(initialValue: meal)
    }

    private var portion: Portion? {
        guard let grams, grams.isFinite, grams > 0 else { return nil }
        return .grams(grams)
    }

    var body: some View {
        Form {
            Section {
                Text(food.name)
                    .bedrockType(.title3)
                    .foregroundStyle(Colors.text)
                NutrientField(title: "Weight", unit: "g", value: $grams)
                    .focused($isWeightFocused)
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
        .onAppear { isWeightFocused = true }
    }

    private func add() {
        guard let portion else { return }
        do {
            try logbook.log(food, portion: portion, to: meal, on: day)
            onLogged()
        } catch LogbookError.invalidPortion {
            saveErrorMessage = String(localized: "Enter a weight above zero.")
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
