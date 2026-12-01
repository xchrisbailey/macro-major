import Bedrock
import MacroMajorKit
import SwiftUI

/// Finds a Food and picks a Portion of it for a Saved meal, without logging anything.
struct FoodPickerSheet: View {
    let search: FoodSearch
    let onPick: (SavedMeal.Item) -> Void

    @State private var query = ""
    @State private var path: [Food] = []
    @State private var results = FoodSearchResults.empty
    /// The query `results` answer, so "no results" isn't shown for a query still being searched.
    @State private var resultsQuery = ""
    @State private var searchErrorMessage: String?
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
            }
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
            .overlay {
                FoodSearchEmptyState(
                    query: query,
                    resultsQuery: resultsQuery,
                    isEmpty: results.history.isEmpty && results.genericFoods.isEmpty,
                    isGenericFoodsAvailable: search.isGenericFoodsAvailable
                )
            }
            .searchable(text: $query, prompt: Text("Search foods"))
            .searchFocused($isSearchFocused)
            .autocorrectionDisabled()
            .navigationTitle("Add to Saved meal")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: Food.self) { food in
                SavedMealPortionForm(food: food, onAdd: onPick)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark", role: .cancel, action: close)
                }
            }
            .alert("Can't search", item: $searchErrorMessage) { _ in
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
    FoodPickerSheet(search: .preview(logbook: .preview()), onPick: { _ in })
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    FoodPickerSheet(search: .preview(logbook: .preview()), onPick: { _ in })
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}
