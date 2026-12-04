import Bedrock
import MacroMajorKit
import SwiftUI

/// Logs calories and Macros typed in directly, with no Food, into a Meal.
struct QuickAddForm: View {
    let logbook: Logbook
    let day: Day

    @State private var meal: Meal
    @State private var name = ""
    @State private var draft = QuickAddDraft()
    @State private var saveErrorMessage: String?
    @FocusState private var isCaloriesFocused: Bool
    @Environment(\.dismiss) private var dismiss

    init(logbook: Logbook, day: Day, meal: Meal) {
        self.logbook = logbook
        self.day = day
        _meal = State(initialValue: meal)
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

                QuickAddNutritionSection(draft: $draft, isCaloriesFocused: $isCaloriesFocused)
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
                        .disabled(draft.macros == .zero)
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
            try logbook.quickAdd(draft.macros, name: name, to: meal, on: day)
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
