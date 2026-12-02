import Bedrock
import MacroMajorKit
import SwiftUI

/// Finds a Food to add to a Recipe with the same search as logging, and can make a Custom
/// food when nothing fits. Pushes the found Food's Portion screen.
struct IngredientSearchView: View {
    let search: FoodSearch
    let logbook: Logbook
    /// The Recipe being edited, which can't be its own ingredient.
    let recipe: FoodReference?
    /// Opens the Portion screen for a Food found some other way, such as a new Custom food.
    let onPick: (Food) -> Void

    @State private var query = ""
    @State private var results = FoodSearchResults.empty
    /// The query `results` answer, so "no results" isn't shown for a query still being searched.
    @State private var resultsQuery = ""
    @State private var searchErrorMessage: String?
    @State private var isCreatingCustomFood = false
    /// Bumped to search again for the same text after a Custom food was created here.
    @State private var searchGeneration = 0
    @FocusState private var isSearchFocused: Bool

    private var history: [Food] {
        results.history.filter { $0.reference != recipe }
    }

    private var isEmpty: Bool {
        history.isEmpty && results.genericFoods.isEmpty && results.brandedFoods.isEmpty
    }

    var body: some View {
        List {
            FoodSearchSection(title: "History", foods: history, destination: RecipeRoute.newIngredient)
            FoodSearchSection(
                title: "Generic foods",
                foods: results.genericFoods,
                credit: "Generic foods from USDA FoodData Central.",
                destination: RecipeRoute.newIngredient
            )
            FoodSearchSection(
                title: "Branded foods",
                foods: results.brandedFoods,
                credit: "Branded foods from USDA FoodData Central.",
                destination: RecipeRoute.newIngredient
            )
            if !isEmpty {
                BrandedFoodsPendingSection(state: search.brandedFoodsState)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Colors.bg)
        .overlay {
            FoodSearchEmptyState(
                query: query,
                resultsQuery: resultsQuery,
                isEmpty: isEmpty,
                isGenericFoodsAvailable: search.isGenericFoodsAvailable,
                brandedFoods: search.brandedFoodsState,
                onCreateCustomFood: createCustomFood
            )
        }
        .searchable(text: $query, prompt: Text("Search foods"))
        .searchFocused($isSearchFocused)
        .autocorrectionDisabled()
        .navigationTitle("Add ingredient")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $isCreatingCustomFood) {
            CustomFoodForm(logbook: logbook, name: query, onSaved: customFoodCreated)
        }
        .alert("Can't search", item: $searchErrorMessage) { _ in
        } message: { message in
            Text(message)
        }
        .task(id: SearchRequest(query: query, generation: searchGeneration)) { await runSearch() }
        // Search again once the branded foods index arrives or a refreshed one is opened.
        .onChange(of: search.brandedFoods) { searchGeneration += 1 }
        .onAppear(perform: focusSearch)
    }

    private func focusSearch() {
        isSearchFocused = true
        #if DEBUG
        if let debugQuery = DebugLaunchOptions.ingredientQuery, query.isEmpty {
            query = debugQuery
        }
        #endif
    }

    private func createCustomFood() {
        isCreatingCustomFood = true
    }

    private func customFoodCreated(_ customFood: CustomFood) {
        searchGeneration += 1
        onPick(customFood.food)
    }

    /// Searches after a short pause in typing; a new keystroke cancels the pending search.
    private func runSearch() async {
        let query = query
        do {
            try await Task.sleep(for: .milliseconds(120))
            results = try await search.results(for: query)
            resultsQuery = query
            #if DEBUG
            if DebugLaunchOptions.opensFirstIngredient, let first = history.first ?? results.genericFoods.first ?? results.brandedFoods.first {
                onPick(first)
            }
            #endif
        } catch is CancellationError {
            // The user typed again.
        } catch {
            searchErrorMessage = error.localizedDescription
        }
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
