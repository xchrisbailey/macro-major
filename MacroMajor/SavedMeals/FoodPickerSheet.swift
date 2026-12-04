import Bedrock
import MacroMajorKit
import SwiftUI

/// Finds a Food and picks a Portion of it for a Saved meal, without logging anything.
struct FoodPickerSheet: View {
    let search: FoodSearch
    let logbook: Logbook
    let onPick: (SavedMeal.Item) -> Void

    @State private var model = FoodSearchModel()
    @State private var path = NavigationPath()
    @State private var isCreatingCustomFood = false
    @State private var keepErrorMessage: String?
    @FocusState private var isSearchFocused: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack(path: $path) {
            // Same groups as the Add food search, without Saved meals: they don't nest.
            List {
                FoodSearchResultsSections(model: model, brandedFoods: search.brandedFoodsState, pick: .pushFood)
            }
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
            .overlay {
                FoodSearchEmptyState(model: model, search: search, onCreateCustomFood: createCustomFood)
            }
            .searchable(text: $model.query, prompt: Text("Search foods"))
            .searchFocused($isSearchFocused)
            .onSubmit(of: .search, model.searchOpenFoodFacts)
            .autocorrectionDisabled()
            .navigationTitle("Add to Saved meal")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: Food.self) { food in
                SavedMealPortionForm(food: food, onAdd: { pick($0, of: food) })
            }
            .attributionDestinations()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark", role: .cancel, action: close)
                }
            }
            .sheet(isPresented: $isCreatingCustomFood) {
                CustomFoodForm(logbook: logbook, name: model.query, onSaved: customFoodCreated)
            }
            .alert("Can't search", item: $model.errorMessage) { _ in
            } message: { message in
                Text(message)
            }
            .alert("Can't keep this product", item: $keepErrorMessage) { _ in
            } message: { message in
                Text(message)
            }
            .task(id: model.request) { await model.run(search) }
            // Search again once the branded foods index arrives or a refreshed one is opened.
            .onChange(of: search.brandedFoods) { model.searchAgain() }
            .onAppear(perform: focusSearch)
        }
    }

    private func focusSearch() {
        isSearchFocused = true
    }

    private func createCustomFood() {
        isCreatingCustomFood = true
    }

    /// Opens the new Custom food's Portion screen so it can be added straight away.
    private func customFoodCreated(_ customFood: CustomFood) {
        model.searchAgain()
        path = NavigationPath([customFood.food])
    }

    /// Saved meal items keep only a FoodReference, so an Open Food Facts product chosen here is
    /// kept on the phone now, for its Log entries to find later.
    private func pick(_ item: SavedMeal.Item, of food: Food) {
        do {
            try logbook.keepOpenFoodFactsProduct(food)
            onPick(item)
        } catch {
            keepErrorMessage = error.localizedDescription
        }
    }

    private func close() {
        dismiss()
    }
}

#Preview("Light") {
    let logbook = Logbook.preview()
    FoodPickerSheet(search: .preview(logbook: logbook), logbook: logbook, onPick: { _ in })
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    FoodPickerSheet(search: .preview(logbook: logbook), logbook: logbook, onPick: { _ in })
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}
