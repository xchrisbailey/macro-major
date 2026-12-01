import Bedrock
import MacroMajorKit
import SwiftUI

/// Picks a different Food for a proposed entry with the one search box, starting from the
/// name the user wrote.
struct TextLogFoodPicker: View {
    let search: FoodSearch
    let onChoose: (Food) -> Void

    @State private var query: String
    @State private var results = FoodSearchResults.empty
    /// The query `results` answer, so "no results" isn't shown for a query still being searched.
    @State private var resultsQuery = ""
    @State private var searchErrorMessage: String?

    init(search: FoodSearch, query: String, onChoose: @escaping (Food) -> Void) {
        self.search = search
        self.onChoose = onChoose
        _query = State(initialValue: query)
    }

    var body: some View {
        List {
            section("History", foods: results.history)
            section("Generic foods", foods: results.genericFoods)
        }
        .scrollContentBackground(.hidden)
        .background(Colors.bg)
        .overlay {
            FoodSearchEmptyState(
                query: query,
                resultsQuery: resultsQuery,
                isEmpty: results.isEmpty,
                isGenericFoodsAvailable: search.isGenericFoodsAvailable
            )
        }
        .searchable(text: $query, prompt: Text("Search foods"))
        .autocorrectionDisabled()
        .navigationTitle("Choose Food")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Can't search", item: $searchErrorMessage) { _ in
        } message: { message in
            Text(message)
        }
        .task(id: query) { await runSearch() }
    }

    @ViewBuilder
    private func section(_ title: LocalizedStringResource, foods: [Food]) -> some View {
        if !foods.isEmpty {
            Section {
                ForEach(foods) { food in
                    Button {
                        onChoose(food)
                    } label: {
                        FoodSearchRow(food: food)
                    }
                }
            } header: {
                Text(title)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            .listRowBackground(Colors.bgSurface)
        }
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
    NavigationStack {
        TextLogFoodPicker(search: .preview(logbook: .preview()), query: "sourdough", onChoose: { _ in })
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    NavigationStack {
        TextLogFoodPicker(search: .preview(logbook: .preview()), query: "flat white", onChoose: { _ in })
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
