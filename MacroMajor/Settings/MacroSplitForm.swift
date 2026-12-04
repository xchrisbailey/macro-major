import Bedrock
import MacroMajorKit
import SwiftUI

/// Edits the Macro split; saving re-splits today's calorie target into grams.
struct MacroSplitForm: View {
    let logbook: Logbook
    let original: MacroSplit
    let units: UnitSystem

    @State private var fields: MacroSplitFields
    @State private var saveErrorMessage: String?
    @Environment(\.dismiss) private var dismiss

    init(logbook: Logbook, macroSplit: MacroSplit, units: UnitSystem) {
        self.logbook = logbook
        original = macroSplit
        self.units = units
        _fields = State(initialValue: MacroSplitFields(macroSplit, units: units))
    }

    var body: some View {
        Form {
            Section {
                NutrientField(title: "Protein", unit: perUnit, value: $fields.protein)
                NutrientField(title: "Fat", unit: "% of calories", value: $fields.fatPercent)
                NutrientField(title: "Fat at least", unit: perUnit, value: $fields.fatFloor)
            } footer: {
                Text("Protein and the fat floor follow your Trend weight. Carbs get the calories left after protein and fat.")
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            .listRowBackground(Colors.bgSurface)

            Section {
                Button("Use Defaults", systemImage: "arrow.counterclockwise", action: useDefaults)
            } footer: {
                Text("Protein 2 g per kg, fat 25% of calories and at least 0.6 g per kg.")
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            .listRowBackground(Colors.bgSurface)
        }
        .scrollContentBackground(.hidden)
        .background(Colors.bg)
        .navigationTitle("Macro Split")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save", systemImage: "checkmark", role: .confirm, action: save)
                    .disabled(!fields.isComplete)
            }
        }
        .alert("Can't save the Macro split", item: $saveErrorMessage) { _ in
        } message: { message in
            Text(message)
        }
    }

    private var perUnit: LocalizedStringResource {
        switch units {
        case .metric: "g per kg"
        case .imperial: "g per lb"
        }
    }

    private func useDefaults() {
        fields = MacroSplitFields(.default, units: units)
    }

    private func save() {
        guard let split = fields.split(in: units, keeping: [original, .default]) else { return }
        do {
            try logbook.setMacroSplit(split)
            dismiss()
        } catch LogbookError.invalidMacroSplit {
            saveErrorMessage = String(localized: "Use numbers of zero or more, and a fat share under 100%.")
        } catch LogbookError.bodyWeightUnknown {
            saveErrorMessage = String(localized: "Log a Weigh-in first: protein and the fat floor are based on your Trend weight.")
        } catch LogbookError.invalidTargets {
            saveErrorMessage = String(localized: "This split leaves no calories for today's Targets.")
        } catch {
            saveErrorMessage = error.localizedDescription
        }
    }
}

#Preview("Light") {
    NavigationStack {
        MacroSplitForm(logbook: .preview(), macroSplit: .default, units: .metric)
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    NavigationStack {
        MacroSplitForm(logbook: .preview(), macroSplit: .default, units: .imperial)
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
