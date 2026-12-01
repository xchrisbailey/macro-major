import Bedrock
import MacroMajorKit
import SwiftUI

/// The one search box: finds a Food as the user types, then opens it to log a Portion.
struct FoodSearchSheet: View {
    let search: FoodSearch
    let logbook: Logbook
    let day: Day
    let meal: Meal

    @State private var query = ""
    @State private var path: [Food] = []
    @State private var results = FoodSearchResults.empty
    /// The query `results` answer, so "no results" isn't shown for a query still being searched.
    @State private var resultsQuery = ""
    @State private var searchErrorMessage: String?
    /// Bumped to search again for the same text after a Custom food or Recipe was created,
    /// edited or deleted.
    @State private var searchGeneration = 0
    @State private var isCreatingCustomFood = false
    @State private var isCreatingRecipe = false
    @FocusState private var isSearchFocused: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack(path: $path) {
            List {
                FoodSearchSection(title: "History", foods: results.history)
                FoodSearchSection(
                    title: "Generic foods",
                    foods: results.genericFoods,
                    credit: "Generic foods from USDA FoodData Central."
                )
                if !results.isEmpty {
                    // The toolbar is hidden while the search field is active, so offer it here too.
                    Section {
                        Button("New Custom food", systemImage: "plus", action: createCustomFood)
                        Button("New Recipe", systemImage: "frying.pan", action: createRecipe)
                    }
                    .listRowBackground(Colors.bgSurface)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
            .overlay {
                FoodSearchEmptyState(
                    query: query,
                    resultsQuery: resultsQuery,
                    isEmpty: results.isEmpty,
                    isGenericFoodsAvailable: search.isGenericFoodsAvailable,
                    onCreateCustomFood: createCustomFood
                )
            }
            .searchable(text: $query, prompt: Text("Search foods"))
            .searchFocused($isSearchFocused)
            .autocorrectionDisabled()
            .navigationTitle("Add to \(meal.title)")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: Food.self) { food in
                LogFoodForm(food: food, logbook: logbook, search: search, day: day, meal: meal, onLogged: close)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark", role: .cancel, action: close)
                }
                ToolbarItem(placement: .primaryAction) {
                    Menu("New", systemImage: "plus") {
                        Button("New Custom food", systemImage: "square.and.pencil", action: createCustomFood)
                        Button("New Recipe", systemImage: "frying.pan", action: createRecipe)
                    }
                }
            }
            .sheet(isPresented: $isCreatingCustomFood) {
                CustomFoodForm(logbook: logbook, name: query, onSaved: customFoodCreated)
            }
            .sheet(isPresented: $isCreatingRecipe) {
                RecipeForm(logbook: logbook, search: search, name: query, onSaved: recipeCreated)
            }
            .alert("Can't search", item: $searchErrorMessage) { _ in
            } message: { message in
                Text(message)
            }
            .task(id: SearchRequest(query: query, generation: searchGeneration)) { await runSearch() }
            .onChange(of: path.isEmpty, pathEmptinessChanged)
            .onAppear(perform: focusSearch)
            #if DEBUG
            .task { await openDebugForms() }
            #endif
        }
    }

    private func focusSearch() {
        isSearchFocused = true
        #if DEBUG
        if let debugQuery = DebugLaunchOptions.foodQuery, query.isEmpty {
            query = debugQuery
        }
        #endif
    }

    #if DEBUG
    /// A sheet presented while this sheet is still appearing is dropped, so wait for it first.
    private func openDebugForms() async {
        guard DebugLaunchOptions.opensNewCustomFood || DebugLaunchOptions.opensNewRecipe else { return }
        try? await Task.sleep(for: .seconds(1))
        isCreatingCustomFood = DebugLaunchOptions.opensNewCustomFood
        isCreatingRecipe = DebugLaunchOptions.opensNewRecipe
    }
    #endif

    /// Back from the Portion screen, where a Custom food or Recipe may have been edited or deleted.
    private func pathEmptinessChanged(wasEmpty: Bool, isEmpty: Bool) {
        if isEmpty { searchGeneration += 1 }
    }

    private func createCustomFood() {
        isCreatingCustomFood = true
    }

    private func createRecipe() {
        isCreatingRecipe = true
    }

    /// Opens the new Recipe's Portion screen so it can be logged straight away.
    private func recipeCreated(_ recipe: Recipe) {
        searchGeneration += 1
        path = [recipe.food]
    }

    /// Opens the new Custom food's Portion screen so it can be logged straight away.
    private func customFoodCreated(_ customFood: CustomFood) {
        searchGeneration += 1
        path = [customFood.food]
    }

    private func close() {
        dismiss()
    }

    /// Searches after a short pause in typing; a new keystroke cancels the pending search.
    private func runSearch() async {
        let query = query
        do {
            try await Task.sleep(for: .milliseconds(120))
            let found = try await search.results(for: query)
            results = found
            resultsQuery = query
            #if DEBUG
            if DebugLaunchOptions.opensFirstFood, path.isEmpty,
               let first = found.history.first ?? found.genericFoods.first {
                path = [first]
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
    FoodSearchSheet(search: .preview(logbook: logbook), logbook: logbook, day: logbook.today, meal: .lunch)
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    FoodSearchSheet(search: .preview(logbook: logbook), logbook: logbook, day: logbook.today, meal: .snacks)
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}
