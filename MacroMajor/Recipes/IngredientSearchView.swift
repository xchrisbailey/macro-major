import Bedrock
import MacroMajorKit
import SwiftUI

/// Finds a Food to add to a Recipe with the same search as logging, including "Search more"
/// on Open Food Facts, and can make a Custom food when nothing fits. Pushes the found Food's
/// Portion screen.
struct IngredientSearchView: View {
    let search: FoodSearch
    let logbook: Logbook
    /// Opens the Portion screen for a Food found some other way, such as a new Custom food.
    let onPick: (Food) -> Void

    @State private var model: FoodSearchModel
    @State private var isCreatingCustomFood = false
    @FocusState private var isSearchFocused: Bool

    /// `recipe` is the Recipe being edited, which can't be its own ingredient.
    init(search: FoodSearch, logbook: Logbook, recipe: FoodReference?, onPick: @escaping (Food) -> Void) {
        self.search = search
        self.logbook = logbook
        self.onPick = onPick
        _model = State(initialValue: FoodSearchModel(excluding: recipe))
    }

    var body: some View {
        List {
            FoodSearchResultsSections(
                model: model,
                brandedFoods: search.brandedFoodsState,
                pick: .push(RecipeRoute.newIngredient)
            )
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
        .navigationTitle("Add ingredient")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $isCreatingCustomFood) {
            CustomFoodForm(logbook: logbook, name: model.query, onSaved: customFoodCreated)
        }
        .alert("Can't search", item: $model.errorMessage) { _ in
        } message: { message in
            Text(message)
        }
        .task(id: model.request) { await runSearch() }
        // Search again once the branded foods index arrives or a refreshed one is opened.
        .onChange(of: search.brandedFoods) { model.searchAgain() }
        .onAppear(perform: focusSearch)
    }

    private func focusSearch() {
        isSearchFocused = true
        #if DEBUG
        if let debugQuery = DebugLaunchOptions.ingredientQuery, model.query.isEmpty {
            model.query = debugQuery
        }
        #endif
    }

    private func createCustomFood() {
        isCreatingCustomFood = true
    }

    private func customFoodCreated(_ customFood: CustomFood) {
        model.searchAgain()
        onPick(customFood.food)
    }

    private func runSearch() async {
        let found = await model.run(search)
        #if DEBUG
        if DebugLaunchOptions.opensFirstIngredient, let first = found?.firstFood {
            onPick(first)
        }
        #endif
    }
}

#Preview("Light") {
    let logbook = Logbook.preview()
    NavigationStack {
        IngredientSearchView(search: .preview(logbook: logbook), logbook: logbook, recipe: nil, onPick: { _ in })
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    NavigationStack {
        IngredientSearchView(search: .preview(logbook: logbook), logbook: logbook, recipe: nil, onPick: { _ in })
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
