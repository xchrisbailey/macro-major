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
    /// The unknown scanned barcode a new Custom food is saved for.
    private let scannedBarcode: Barcode?

    @State private var draft: CustomFoodDraft
    @State private var saveErrorMessage: String?
    @FocusState private var isNameFocused: Bool
    @Environment(\.dismiss) private var dismiss

    /// Creates a Custom food, starting from `name` (usually the search text). With a
    /// `barcode`, the next scan of it finds this Custom food.
    init(logbook: Logbook, name: String, barcode: Barcode? = nil, onSaved: @escaping (CustomFood) -> Void) {
        self.logbook = logbook
        original = nil
        id = UUID()
        scannedBarcode = barcode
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
        scannedBarcode = nil
        self.onSaved = onSaved
        self.onDeleted = onDeleted
        _draft = State(initialValue: CustomFoodDraft(customFood))
    }

    private var customFood: CustomFood? {
        draft.customFood(id: id, barcode: original?.barcode ?? scannedBarcode?.digits)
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

                if let barcode = scannedBarcode {
                    ScannedBarcodeSection(barcode: barcode)
                }

                CustomFoodBasisSection(draft: $draft)
                CustomFoodMacrosSection(draft: $draft)
                CustomFoodExtraNutrientsSection(draft: $draft)
                CustomFoodMeasuresSection(measures: $draft.measures)

                if original != nil {
                    DeleteCustomFoodSection(onDelete: delete)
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
            .onAppear(perform: focusName)
        }
    }

    /// A new Custom food without a name starts at the name; otherwise the keyboard stays down.
    private func focusName() {
        isNameFocused = original == nil && draft.name.isEmpty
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

#Preview("Unknown barcode, dark") {
    CustomFoodForm(logbook: .preview(), name: "", barcode: Barcode("0012345678905"), onSaved: { _ in })
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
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
