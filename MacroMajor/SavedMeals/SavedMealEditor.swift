import Bedrock
import MacroMajorKit
import SwiftUI

/// Names a Saved meal and picks its items: a new one from scratch or from a logged Meal, or
/// an existing one. Log entries already logged from it never change.
struct SavedMealEditor: View {
    let logbook: Logbook
    let search: FoodSearch
    let isNew: Bool

    @State private var savedMeal: SavedMeal
    @State private var adjustingItem: SavedMeal.Item?
    @State private var isAddingFood = false
    @State private var isConfirmingDelete = false
    @State private var saveErrorMessage: String?
    @FocusState private var isNameFocused: Bool
    @Environment(\.dismiss) private var dismiss

    init(logbook: Logbook, search: FoodSearch, draft: SavedMealDraft) {
        self.logbook = logbook
        self.search = search
        isNew = draft.isNew
        _savedMeal = State(initialValue: draft.savedMeal)
    }

    private var canSave: Bool {
        !savedMeal.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !savedMeal.items.isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $savedMeal.name, prompt: Text("Weekday breakfast"))
                        .bedrockType(.body)
                        .textInputAutocapitalization(.sentences)
                        .submitLabel(.done)
                        .focused($isNameFocused)
                }
                .listRowBackground(Colors.bgSurface)

                SavedMealItemsSection(items: savedMeal.items, onAdjust: adjust, onRemove: remove) {
                    Button("Add food", systemImage: "plus", action: addFood)
                        .bedrockType(.body)
                }

                if !savedMeal.items.isEmpty {
                    SavedMealTotalsSection(totals: savedMeal.totals)
                }

                if !isNew {
                    Section {
                        Button("Delete Saved meal", systemImage: "trash", role: .destructive, action: confirmDelete)
                            .bedrockType(.body)
                            .confirmationDialog("Delete this Saved meal?", isPresented: $isConfirmingDelete) {
                                Button("Delete Saved meal", role: .destructive, action: delete)
                            } message: {
                                Text("Log entries already logged from it stay as they are.")
                            }
                    }
                    .listRowBackground(Colors.bgSurface)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
            .navigationTitle(isNew ? "New Saved meal" : "Edit Saved meal")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(item: $adjustingItem) { item in
                SavedMealPortionForm(item: item, onAdjust: replace)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark", role: .cancel, action: cancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", systemImage: "checkmark", role: .confirm, action: save)
                        .disabled(!canSave)
                }
            }
            .sheet(isPresented: $isAddingFood) {
                FoodPickerSheet(search: search, logbook: logbook, onPick: append)
            }
            .alert("Can't save this Saved meal", item: $saveErrorMessage) { _ in
            } message: { message in
                Text(message)
            }
            .onAppear(perform: focusName)
        }
    }

    private func focusName() {
        isNameFocused = isNew && savedMeal.name.isEmpty
    }

    private func adjust(_ item: SavedMeal.Item) {
        adjustingItem = item
    }

    private func replace(_ item: SavedMeal.Item) {
        if let index = savedMeal.items.firstIndex(where: { $0.id == item.id }) {
            savedMeal.items[index] = item
        }
        adjustingItem = nil
    }

    private func remove(_ item: SavedMeal.Item) {
        savedMeal.items.removeAll { $0.id == item.id }
    }

    private func addFood() {
        isAddingFood = true
    }

    private func append(_ item: SavedMeal.Item) {
        savedMeal.items.append(item)
        isAddingFood = false
    }

    private func cancel() {
        dismiss()
    }

    private func confirmDelete() {
        isConfirmingDelete = true
    }

    private func save() {
        do {
            if isNew {
                try logbook.createSavedMeal(named: savedMeal.name, items: savedMeal.items)
            } else {
                try logbook.updateSavedMeal(savedMeal)
            }
            dismiss()
        } catch LogbookError.invalidSavedMeal {
            saveErrorMessage = String(localized: "Give the Saved meal a name and at least one item.")
        } catch LogbookError.savedMealNotFound {
            saveErrorMessage = String(localized: "This Saved meal was deleted in another window.")
        } catch {
            saveErrorMessage = error.localizedDescription
        }
    }

    private func delete() {
        do {
            try logbook.deleteSavedMeal(id: savedMeal.id)
            dismiss()
        } catch {
            saveErrorMessage = error.localizedDescription
        }
    }
}

#Preview("Light") {
    let logbook = Logbook.preview()
    SavedMealEditor(logbook: logbook, search: .preview(logbook: logbook), draft: SavedMealDraft(savedMeal: .previewBreakfast, isNew: false))
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    SavedMealEditor(logbook: logbook, search: .preview(logbook: logbook), draft: .new())
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}
