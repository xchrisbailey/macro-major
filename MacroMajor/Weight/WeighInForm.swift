import Bedrock
import MacroMajorKit
import SwiftUI

/// Logs a new Weigh-in, or edits or deletes an existing one, in the user's units.
struct WeighInForm: View {
    let logbook: Logbook
    let units: UnitSystem
    /// The Weigh-in being edited, or `nil` to log a new one.
    let original: WeighIn?
    /// The original weight as shown in the field, rounded to one decimal.
    private let originalWeight: Double?

    @State private var weight: Double?
    @State private var weighedAt: Date
    @State private var isConfirmingDelete = false
    @State private var saveErrorMessage: String?
    @FocusState private var isWeightFocused: Bool
    @Environment(\.dismiss) private var dismiss

    init(logbook: Logbook, units: UnitSystem, editing original: WeighIn? = nil) {
        self.logbook = logbook
        self.units = units
        self.original = original
        originalWeight = original.map { ($0.weight.bodyWeight(in: units).value * 10).rounded() / 10 }
        _weight = State(initialValue: originalWeight)
        _weighedAt = State(initialValue: original?.weighedAt ?? .now)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    NutrientField(title: "Weight", unit: units.bodyWeightSymbol, value: $weight)
                        .focused($isWeightFocused)
                    DatePicker("Time", selection: $weighedAt, in: ...Date.now)
                        .bedrockType(.body)
                }
                .listRowBackground(Colors.bgSurface)

                if original != nil {
                    Section {
                        Button("Delete Weigh-in", systemImage: "trash", role: .destructive, action: confirmDelete)
                            .confirmationDialog("Delete this Weigh-in?", isPresented: $isConfirmingDelete) {
                                Button("Delete Weigh-in", role: .destructive, action: delete)
                            } message: {
                                Text("It's removed from your Trend weight.")
                            }
                    }
                    .listRowBackground(Colors.bgSurface)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
            .navigationTitle(original == nil ? "Log Weigh-in" : "Edit Weigh-in")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark", role: .cancel, action: cancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", systemImage: "checkmark", role: .confirm, action: save)
                        .disabled(weight == nil)
                }
            }
            .alert("Can't save this Weigh-in", item: $saveErrorMessage) { _ in
            } message: { message in
                Text(message)
            }
            .onAppear { isWeightFocused = original == nil }
        }
    }

    private func cancel() {
        dismiss()
    }

    private func confirmDelete() {
        isConfirmingDelete = true
    }

    private func save() {
        guard let weight else { return }
        let measurement = Measurement(value: weight, unit: units.bodyWeightUnit)
        do {
            if var weighIn = original {
                // Only a changed field replaces the stored weight, so editing just the time
                // doesn't round the weight to what the field shows.
                if weight != originalWeight {
                    weighIn.weight = measurement
                }
                weighIn.weighedAt = weighedAt
                try logbook.updateWeighIn(weighIn)
            } else {
                try logbook.logWeighIn(measurement, at: weighedAt)
            }
            dismiss()
        } catch WeighInError.invalidWeight {
            saveErrorMessage = String(localized: "Enter a weight above zero.")
        } catch WeighInError.notFound {
            saveErrorMessage = String(localized: "This Weigh-in was deleted in another window.")
        } catch {
            saveErrorMessage = error.localizedDescription
        }
    }

    private func delete() {
        guard let original else { return }
        do {
            try logbook.deleteWeighIn(id: original.id)
            dismiss()
        } catch {
            saveErrorMessage = error.localizedDescription
        }
    }
}

#Preview("Light") {
    WeighInForm(logbook: .preview(), units: .metric)
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.previewWithWeighIns()
    WeighInForm(logbook: logbook, units: .imperial, editing: (try? logbook.weightHistory())?.weighIns.last)
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}
