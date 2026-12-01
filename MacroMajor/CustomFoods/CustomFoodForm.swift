import Bedrock
import MacroMajorKit
import SwiftUI

/// Creates or edits a Custom food: the label's values per serving or per 100 g, the extra
/// nutrients, and the user's own Measures. Editing never changes past Log entries.
struct CustomFoodForm: View {
    let logbook: Logbook
    /// The Custom food being edited; `nil` when creating one.
    let original: CustomFood?
    let onSaved: (CustomFood) -> Void
    var onDeleted: () -> Void = {}
    /// The id a new Custom food is saved under, or the edited one's.
    private let id: UUID

    @State private var draft: CustomFoodDraft
    @State private var isConfirmingDelete = false
    @State private var saveErrorMessage: String?
    @FocusState private var isNameFocused: Bool
    @Environment(\.dismiss) private var dismiss

    /// Creates a Custom food, starting from `name` (usually the search text).
    init(logbook: Logbook, name: String, onSaved: @escaping (CustomFood) -> Void) {
        self.logbook = logbook
        original = nil
        id = UUID()
        self.onSaved = onSaved
        _draft = State(initialValue: CustomFoodDraft(name: name.trimmingCharacters(in: .whitespacesAndNewlines)))
    }

    init(
        logbook: Logbook,
        editing customFood: CustomFood,
        onSaved: @escaping (CustomFood) -> Void,
        onDeleted: @escaping () -> Void
    ) {
        self.logbook = logbook
        original = customFood
        id = customFood.id
        self.onSaved = onSaved
        self.onDeleted = onDeleted
        _draft = State(initialValue: CustomFoodDraft(customFood))
    }

    private var customFood: CustomFood? {
        draft.customFood(id: id, barcode: original?.barcode)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $draft.name, prompt: Text("Name"))
                        .textInputAutocapitalization(.sentences)
                        .focused($isNameFocused)
                }
                .listRowBackground(Colors.bgSurface)

                basisSection
                macrosSection
                extraNutrientsSection
                measuresSection

                if original != nil {
                    deleteSection
                }
            }
            .bedrockType(.body)
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
            .navigationTitle(original == nil ? "New Custom food" : "Edit Custom food")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark", role: .cancel, action: cancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", systemImage: "checkmark", role: .confirm, action: save)
                        .disabled(customFood == nil)
                }
            }
            .alert("Can't save this", item: $saveErrorMessage) { _ in
            } message: { message in
                Text(message)
            }
            .onAppear {
                isNameFocused = original == nil && draft.name.isEmpty
            }
        }
    }

    private var basisSection: some View {
        Section {
            Picker("Values are for", selection: $draft.basis) {
                Text("One serving").tag(CustomFoodDraft.Basis.serving)
                Text("100 g").tag(CustomFoodDraft.Basis.per100Grams)
            }
            .pickerStyle(.segmented)
            if draft.basis == .serving {
                LabeledContent {
                    TextField("Serving name", text: $draft.servingName, prompt: Text(CustomFoodDraft.defaultServingName))
                        .textInputAutocapitalization(.never)
                        .multilineTextAlignment(.trailing)
                } label: {
                    Text("Serving")
                        .foregroundStyle(Colors.text)
                }
                NutrientField(title: "Serving weight", unit: "g", value: $draft.servingGrams)
            }
        } header: {
            sectionHeader("Values are for")
        } footer: {
            if draft.basis == .serving {
                Text("Copy the serving from the label, such as 1 bar (60 g).")
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
        }
        .listRowBackground(Colors.bgSurface)
    }

    private var macrosSection: some View {
        Section {
            NutrientField(title: "Calories", unit: "kcal", value: $draft.calories)
            NutrientField(title: "Protein", unit: "g", value: $draft.protein)
            NutrientField(title: "Carbs", unit: "g", value: $draft.carbs)
            NutrientField(title: "Fat", unit: "g", value: $draft.fat)
        } header: {
            sectionHeader("Calories and Macros")
        }
        .listRowBackground(Colors.bgSurface)
    }

    private var extraNutrientsSection: some View {
        Section {
            NutrientField(title: "Fiber", unit: "g", value: $draft.fiber, prompt: Text("Optional"))
            NutrientField(title: "Sugar", unit: "g", value: $draft.sugar, prompt: Text("Optional"))
            NutrientField(title: "Saturated fat", unit: "g", value: $draft.saturatedFat, prompt: Text("Optional"))
            NutrientField(title: "Sodium", unit: "mg", value: $draft.sodium, prompt: Text("Optional"))
        } header: {
            sectionHeader("More nutrients")
        } footer: {
            Text("Leave a nutrient empty if the label doesn't list it.")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }

    private var measuresSection: some View {
        Section {
            ForEach($draft.measures) { $measure in
                MeasureDraftRow(measure: $measure)
            }
            .onDelete(perform: deleteMeasures)
            Button("Add Measure", systemImage: "plus", action: addMeasure)
        } header: {
            sectionHeader("Measures")
        } footer: {
            Text("Other units to log it in, such as 1 slice (38 g). Grams and ounces are always offered.")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }

    private var deleteSection: some View {
        Section {
            Button("Delete Custom food", role: .destructive) {
                isConfirmingDelete = true
            }
            .confirmationDialog("Delete this Custom food?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
                Button("Delete Custom food", role: .destructive, action: delete)
            } message: {
                Text("It won't appear in search any more. Foods you already logged stay in your log.")
            }
        }
        .listRowBackground(Colors.bgSurface)
    }

    private func sectionHeader(_ title: LocalizedStringResource) -> some View {
        Text(title)
            .bedrockType(.caption)
            .foregroundStyle(Colors.textMuted)
    }

    private func addMeasure() {
        draft.measures.append(MeasureDraft())
    }

    private func deleteMeasures(at offsets: IndexSet) {
        draft.measures.remove(atOffsets: offsets)
    }

    private func cancel() {
        dismiss()
    }

    private func save() {
        guard let customFood else { return }
        do {
            let saved = original == nil
                ? try logbook.createCustomFood(customFood)
                : try logbook.updateCustomFood(customFood)
            onSaved(saved)
            dismiss()
        } catch let error as CustomFoodError {
            saveErrorMessage = error.message
        } catch {
            saveErrorMessage = error.localizedDescription
        }
    }

    private func delete() {
        guard let original else { return }
        do {
            try logbook.deleteCustomFood(id: original.id)
            dismiss()
            onDeleted()
        } catch let error as CustomFoodError {
            saveErrorMessage = error.message
        } catch {
            saveErrorMessage = error.localizedDescription
        }
    }
}

#Preview("New, light") {
    CustomFoodForm(logbook: .preview(), name: "Protein bar", onSaved: { _ in })
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}

#Preview("Edit, dark") {
    let logbook = Logbook.preview()
    CustomFoodForm(logbook: logbook, editing: .previewProteinBar, onSaved: { _ in }, onDeleted: {})
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}

#Preview("Edit, light") {
    let logbook = Logbook.preview()
    CustomFoodForm(logbook: logbook, editing: .previewSourdough, onSaved: { _ in }, onDeleted: {})
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}
