import Bedrock
import MacroMajorKit
import SwiftUI

/// Logs calories and Macros typed in directly, with no Food, into a Meal.
struct QuickAddForm: View {
    let logbook: Logbook
    let day: Day

    @State private var meal: Meal
    @State private var name = ""
    @State private var calories: Double?
    @State private var protein: Double?
    @State private var carbs: Double?
    @State private var fat: Double?
    @State private var saveErrorMessage: String?
    @FocusState private var isCaloriesFocused: Bool
    @Environment(\.dismiss) private var dismiss

    init(logbook: Logbook, day: Day, meal: Meal) {
        self.logbook = logbook
        self.day = day
        _meal = State(initialValue: meal)
    }

    private var macros: Macros {
        Macros(calories: calories ?? 0, protein: protein ?? 0, carbs: carbs ?? 0, fat: fat ?? 0)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Meal", selection: $meal) {
                        ForEach(Meal.allCases) { meal in
                            Text(meal.title).tag(meal)
                        }
                    }
                    TextField("Name (optional)", text: $name)
                        .textInputAutocapitalization(.sentences)
                }
                .listRowBackground(Colors.bgSurface)

                Section {
                    NutrientField(title: "Calories", unit: "kcal", value: $calories)
                        .focused($isCaloriesFocused)
                    NutrientField(title: "Protein", unit: "g", value: $protein)
                    NutrientField(title: "Carbs", unit: "g", value: $carbs)
                    NutrientField(title: "Fat", unit: "g", value: $fat)
                }
                .listRowBackground(Colors.bgSurface)
            }
            .bedrockType(.body)
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
            .navigationTitle("Quick add")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark", role: .cancel, action: cancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add", systemImage: "checkmark", role: .confirm, action: add)
                        .disabled(macros == .zero)
                }
            }
            .alert("Can't add this", item: $saveErrorMessage) { _ in
            } message: { message in
                Text(message)
            }
            .onAppear { isCaloriesFocused = true }
        }
    }

    private func cancel() {
        dismiss()
    }

    private func add() {
        do {
            try logbook.quickAdd(macros, name: name, to: meal, on: day)
            dismiss()
        } catch LogbookError.invalidQuickAdd {
            saveErrorMessage = String(localized: "Enter calories or Macros of zero or more.")
        } catch {
            saveErrorMessage = error.localizedDescription
        }
    }
}

#Preview("Light") {
    let logbook = Logbook.preview()
    QuickAddForm(logbook: logbook, day: logbook.today, meal: .lunch)
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    QuickAddForm(logbook: logbook, day: logbook.today, meal: .dinner)
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}
