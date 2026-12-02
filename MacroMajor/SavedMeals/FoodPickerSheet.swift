import Bedrock
import MacroMajorKit
import SwiftUI

/// Finds a Food and picks a Portion of it for a Saved meal, without logging anything.
struct FoodPickerSheet: View {
    let search: FoodSearch
    let logbook: Logbook
    let onPick: (SavedMeal.Item) -> Void

    @State private var query = ""
    @State private var path = NavigationPath()
    @State private var results = FoodSearchResults.empty
    /// The query `results` answer, so "no results" isn't shown for a query still being searched.
    @State private var resultsQuery = ""
    @State private var searchErrorMessage: String?
    @State private var isCreatingCustomFood = false
    @State private var searchMore = SearchMore()
    @State private var keepErrorMessage: String?
    @FocusState private var isSearchFocused: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack(path: $path) {
            // Same groups as the Add food search, without Saved meals: they don't nest.
            List {
                FoodSearchSection(title: "History", foods: results.history)
                FoodSearchSection(
                    title: "Generic foods",
                    foods: results.genericFoods,
                    credit: "Generic foods from USDA FoodData Central."
                )
                FoodSearchSection(
                    title: "Branded foods",
                    foods: results.brandedFoods,
                    credit: "Branded foods from USDA FoodData Central."
                )
                if !isLocallyEmpty {
                    BrandedFoodsPendingSection(state: search.brandedFoodsState)
                }
                if showsSearchMore {
                    SearchMoreSection(query: query, phase: searchMorePhase, onSearch: searchOpenFoodFacts)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
            .overlay {
                FoodSearchEmptyState(
                    query: query,
                    resultsQuery: resultsQuery,
                    isEmpty: isLocallyEmpty && searchMorePhase == nil,
                    isGenericFoodsAvailable: search.isGenericFoodsAvailable,
                    brandedFoods: search.brandedFoodsState,
                    onCreateCustomFood: createCustomFood,
                    onSearchMore: searchOpenFoodFacts
                )
            }
            .searchable(text: $query, prompt: Text("Search foods"))
            .searchFocused($isSearchFocused)
            .onSubmit(of: .search, searchOpenFoodFacts)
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
                CustomFoodForm(logbook: logbook, name: query, onSaved: customFoodCreated)
            }
            .alert("Can't search", item: $searchErrorMessage) { _ in
            } message: { message in
                Text(message)
            }
            .alert("Can't keep this product", item: $keepErrorMessage) { _ in
            } message: { message in
                Text(message)
            }
            .task(id: query) { await runSearch() }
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

    private var isLocallyEmpty: Bool {
        results.history.isEmpty && results.genericFoods.isEmpty && results.brandedFoods.isEmpty
    }

    private var searchMorePhase: SearchMorePhase? {
        searchMore.phase(for: query)
    }

    /// Below the local results once they answer the typed text. With no local results, the
    /// empty state offers the search until it has been asked for.
    private var showsSearchMore: Bool {
        !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && resultsQuery == query
            && (!isLocallyEmpty || searchMorePhase != nil)
    }

    /// Runs only on press, never as the user types: Open Food Facts allows a few searches a minute.
    private func searchOpenFoodFacts() {
        let query = query
        Task { await searchMore.search(query) }
    }

    private func close() {
        dismiss()
    }

    /// Searches after a short pause in typing; a new keystroke cancels the pending search.
    private func runSearch() async {
        let query = query
        do {
            try await Task.sleep(for: .milliseconds(120))
            results = try await search.results(for: query)
            resultsQuery = query
        } catch is CancellationError {
            // The user typed again.
        } catch {
            searchErrorMessage = error.localizedDescription
        }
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
