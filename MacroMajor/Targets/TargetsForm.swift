import Bedrock
import MacroMajorKit
import SwiftUI

/// Targets typed in by hand, applying from the Day being viewed.
struct TargetsForm: View {
    let logbook: Logbook
    let day: Day

    @State private var calories: Double?
    @State private var protein: Double?
    @State private var carbs: Double?
    @State private var fat: Double?
    @State private var saveErrorMessage: String?
    @Environment(\.dismiss) private var dismiss

    init(logbook: Logbook, day: Day, current: Targets?) {
        self.logbook = logbook
        self.day = day
        _calories = State(initialValue: current?.macros.calories)
        _protein = State(initialValue: current?.macros.protein)
        _carbs = State(initialValue: current?.macros.carbs)
        _fat = State(initialValue: current?.macros.fat)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    NutrientField(title: "Calories", unit: "kcal", value: $calories)
                    NutrientField(title: "Protein", unit: "g", value: $protein)
                    NutrientField(title: "Carbs", unit: "g", value: $carbs)
                    NutrientField(title: "Fat", unit: "g", value: $fat)
                } footer: {
                    Text("These apply from this Day onward. Earlier Days keep the Targets they had.")
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
                .listRowBackground(Colors.bgSurface)
            }
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
            .navigationTitle("Targets")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark", role: .cancel, action: cancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", systemImage: "checkmark", role: .confirm, action: save)
                        .disabled(calories == nil)
                }
            }
            .alert("Can't save Targets", item: $saveErrorMessage) { _ in
            } message: { message in
                Text(message)
            }
        }
    }

    private func cancel() {
        dismiss()
    }

    private func save() {
        let targets = Targets(calories: calories ?? 0, protein: protein ?? 0, carbs: carbs ?? 0, fat: fat ?? 0)
        do {
            try logbook.setTargets(targets, from: day)
            dismiss()
        } catch LogbookError.invalidTargets {
            saveErrorMessage = String(localized: "Calories need to be above zero, and Macros zero or more.")
        } catch {
            saveErrorMessage = error.localizedDescription
        }
    }
}

#Preview("Light") {
    let logbook = Logbook.preview(withTargets: false)
    TargetsForm(logbook: logbook, day: logbook.today, current: nil)
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    TargetsForm(
        logbook: logbook,
        day: logbook.today,
        current: Targets(calories: 2200, protein: 160, carbs: 220, fat: 70)
    )
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
