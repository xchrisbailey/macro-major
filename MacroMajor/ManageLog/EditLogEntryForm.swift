import Bedrock
import MacroMajorKit
import SwiftUI

/// Changes a Log entry's Portion, Meal or Day, or deletes it.
struct EditLogEntryForm: View {
    let entry: LogEntry
    let logbook: Logbook

    @State private var grams: Double?
    @State private var meal: Meal
    @State private var date: Date
    @State private var isConfirmingDelete = false
    @State private var saveErrorMessage: String?
    @Environment(\.dismiss) private var dismiss

    init(entry: LogEntry, logbook: Logbook) {
        self.entry = entry
        self.logbook = logbook
        _grams = State(initialValue: entry.portion?.grams)
        _meal = State(initialValue: entry.meal)
        _date = State(initialValue: entry.day.startDate(in: logbook.calendar))
    }

    /// The Portion in the field, `nil` while it isn't a weight anyone could have eaten.
    /// Edits are in grams until a Food's Measures can be picked here.
    private var portion: Portion? {
        guard let grams, grams.isFinite, grams > 0 else { return nil }
        return .grams(grams)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(entry.name ?? String(localized: "Quick add"))
                        .bedrockType(.title3)
                        .foregroundStyle(Colors.text)
                    if entry.portion != nil {
                        NutrientField(title: "Weight", unit: "g", value: $grams)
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
                    QuickAddNutritionSection(macros: entry.nutrition.macros)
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
                        .disabled(entry.portion != nil && portion == nil)
                }
            }
            .alert("Can't save this Log entry", item: $saveErrorMessage) { _ in
            } message: { message in
                Text(message)
            }
        }
    }

    private func cancel() {
        dismiss()
    }

    private func confirmDelete() {
        isConfirmingDelete = true
    }

    private func save() {
        do {
            // Only a changed weight is passed on, so moving an entry never rescales its
            // nutrition through a rounded field value.
            let changedPortion = portion == entry.portion ? nil : portion
            try logbook.updateLogEntry(
                entry.id,
                portion: changedPortion,
                meal: meal,
                day: Day(date, calendar: logbook.calendar)
            )
            dismiss()
        } catch LogbookError.invalidPortion {
            saveErrorMessage = String(localized: "Enter a weight above zero.")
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
    let entry = (try? logbook.summary(for: logbook.today))?.entries(in: .dinner).first
    if let entry {
        EditLogEntryForm(entry: entry, logbook: logbook)
            .tint(Colors.primary)
            .bedrockFontSet(.katagami)
    }
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    let entry = (try? logbook.summary(for: logbook.today))?.entries(in: .lunch).first
    if let entry {
        EditLogEntryForm(entry: entry, logbook: logbook)
            .tint(Colors.primary)
            .bedrockFontSet(.katagami)
            .preferredColorScheme(.dark)
    }
}
