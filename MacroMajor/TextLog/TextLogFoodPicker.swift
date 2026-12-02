import Bedrock
import MacroMajorKit
import SwiftUI

/// Picks a different Food for a proposed entry with the one search box, starting from the
/// name the user wrote, or makes a Custom food when nothing fits.
struct TextLogFoodPicker: View {
    let search: FoodSearch
    let logbook: Logbook
    let onChoose: (Food) -> Void

    @State private var query: String
    @State private var results = FoodSearchResults.empty
    /// The query `results` answer, so "no results" isn't shown for a query still being searched.
    @State private var resultsQuery = ""
    @State private var searchErrorMessage: String?
    @State private var isCreatingCustomFood = false

    init(search: FoodSearch, logbook: Logbook, query: String, onChoose: @escaping (Food) -> Void) {
        self.search = search
        self.logbook = logbook
        self.onChoose = onChoose
        _query = State(initialValue: query)
    }

    var body: some View {
        List {
            TextLogFoodSection(title: "History", foods: results.history, onChoose: onChoose)
            TextLogFoodSection(title: "Generic foods", foods: results.genericFoods, onChoose: onChoose)
            TextLogFoodSection(title: "Branded foods", foods: results.brandedFoods, onChoose: onChoose)
            if !results.isEmpty {
                BrandedFoodsPendingSection(state: search.brandedFoodsState)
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
                brandedFoods: search.brandedFoodsState,
                onCreateCustomFood: createCustomFood
            )
        }
        .searchable(text: $query, prompt: Text("Search foods"))
        .autocorrectionDisabled()
        .navigationTitle("Choose Food")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $isCreatingCustomFood) {
            CustomFoodForm(logbook: logbook, name: query, onSaved: customFoodCreated)
        }
        .alert("Can't search", item: $searchErrorMessage) { _ in
        } message: { message in
            Text(message)
        }
        .task(id: query) { await runSearch() }
    }

    private func createCustomFood() {
        isCreatingCustomFood = true
    }

    private func customFoodCreated(_ customFood: CustomFood) {
        onChoose(customFood.food)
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
    NavigationStack {
        TextLogFoodPicker(search: .preview(logbook: logbook), logbook: logbook, query: "sourdough", onChoose: { _ in })
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    NavigationStack {
        TextLogFoodPicker(search: .preview(logbook: logbook), logbook: logbook, query: "flat white", onChoose: { _ in })
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
