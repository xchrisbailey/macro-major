import Bedrock
import MacroMajorKit
import SwiftUI

/// Creates or edits a Recipe: its ingredients from search, and how much it makes. Editing
/// never changes past Log entries.
struct RecipeForm: View {
    let logbook: Logbook
    let search: FoodSearch
    /// The Recipe being edited; `nil` when creating one.
    let original: Recipe?
    let onSaved: (Recipe) -> Void
    var onDeleted: () -> Void = {}
    /// The id a new Recipe is saved under, or the edited one's.
    private let id: UUID

    @State private var draft: RecipeDraft
    /// Holds RecipeRoutes, plus the Sources and Licenses screen from ingredient search's credit.
    @State private var path = NavigationPath()
    @State private var saveErrorMessage: String?
    @FocusState private var isNameFocused: Bool
    @Environment(\.dismiss) private var dismiss

    /// Creates a Recipe, starting from `name` (usually the search text).
    init(logbook: Logbook, search: FoodSearch, name: String, onSaved: @escaping (Recipe) -> Void) {
        self.logbook = logbook
        self.search = search
        original = nil
        id = UUID()
        self.onSaved = onSaved
        _draft = State(initialValue: RecipeDraft(name: name.trimmingCharacters(in: .whitespacesAndNewlines)))
    }

    init(
        logbook: Logbook,
        search: FoodSearch,
        editing recipe: Recipe,
        onSaved: @escaping (Recipe) -> Void,
        onDeleted: @escaping () -> Void
    ) {
        self.logbook = logbook
        self.search = search
        original = recipe
        id = recipe.id
        self.onSaved = onSaved
        self.onDeleted = onDeleted
        _draft = State(initialValue: RecipeDraft(recipe))
    }

    private var recipe: Recipe? {
        draft.recipe(id: id)
    }

    var body: some View {
        NavigationStack(path: $path) {
            Form {
                Section {
                    TextField("Name", text: $draft.name, prompt: Text("Name"))
                        .textInputAutocapitalization(.sentences)
                        .focused($isNameFocused)
                }
                .listRowBackground(Colors.bgSurface)

                RecipeIngredientsSection(ingredients: $draft.ingredients)
                RecipeYieldSection(draft: $draft)

                if let recipe {
                    RecipeNutritionSection(recipe: recipe)
                }

                if original != nil {
                    DeleteRecipeSection(onDelete: delete)
                }
            }
            .bedrockType(.body)
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
            .navigationTitle(original == nil ? "New Recipe" : "Edit Recipe")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: RecipeRoute.self) { route in
                RecipeRouteView(
                    route: route,
                    search: search,
                    logbook: logbook,
                    recipe: original?.reference,
                    onAdd: addIngredient,
                    onChange: changeIngredient,
                    onPick: pickFood
                )
            }
            .attributionDestinations()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark", role: .cancel, action: cancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", systemImage: "checkmark", role: .confirm, action: save)
                        .disabled(recipe == nil)
                }
            }
            .alert("Can't save this", item: $saveErrorMessage) { _ in
            } message: { message in
                Text(message)
            }
            .onAppear(perform: focusName)
        }
    }

    /// A new Recipe without a name starts at the name; otherwise the keyboard stays down.
    private func focusName() {
        isNameFocused = original == nil && draft.name.isEmpty
        #if DEBUG
        if DebugLaunchOptions.ingredientQuery != nil, path.isEmpty {
            path = NavigationPath([RecipeRoute.addIngredient])
        }
        #endif
    }

    /// Back to the form with the new ingredient at the end of the list.
    private func addIngredient(_ food: Food, _ portion: Portion) {
        draft.ingredients.append(IngredientDraft(ingredient: RecipeIngredient(food: food, portion: portion)))
        path = NavigationPath()
    }

    private func changeIngredient(_ draftID: IngredientDraft.ID, _ portion: Portion) {
        if let index = draft.ingredients.firstIndex(where: { $0.id == draftID }) {
            let kept = draft.ingredients[index].ingredient.keptFood
            draft.ingredients[index].ingredient = RecipeIngredient(food: kept, portion: portion)
        }
        path = NavigationPath()
    }

    /// A Food picked outside the result rows, such as a Custom food made from ingredient
    /// search, goes straight to its Portion screen.
    private func pickFood(_ food: Food) {
        path.append(RecipeRoute.newIngredient(food))
    }

    private func cancel() {
        dismiss()
    }

    private func save() {
        guard let recipe else { return }
        do {
            let saved = original == nil
                ? try logbook.createRecipe(recipe)
                : try logbook.updateRecipe(recipe)
            onSaved(saved)
            dismiss()
        } catch let error as RecipeError {
            saveErrorMessage = error.message
        } catch {
            saveErrorMessage = error.localizedDescription
        }
    }

    private func delete() {
        guard let original else { return }
        do {
            try logbook.deleteRecipe(id: original.id)
            dismiss()
            onDeleted()
        } catch let error as RecipeError {
            saveErrorMessage = error.message
        } catch {
            saveErrorMessage = error.localizedDescription
        }
    }
}

#Preview("New, light") {
    let logbook = Logbook.preview()
    RecipeForm(logbook: logbook, search: .preview(logbook: logbook), name: "Chili", onSaved: { _ in })
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}

#Preview("Edit, dark") {
    let logbook = Logbook.preview()
    RecipeForm(logbook: logbook, search: .preview(logbook: logbook), editing: .previewOvernightOats, onSaved: { _ in }, onDeleted: {})
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}

#Preview("Edit, light") {
    let logbook = Logbook.preview()
    RecipeForm(logbook: logbook, search: .preview(logbook: logbook), editing: .previewHummusBake, onSaved: { _ in }, onDeleted: {})
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}
