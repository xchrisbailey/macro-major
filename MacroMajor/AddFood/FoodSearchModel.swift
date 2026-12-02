import Foundation
import MacroMajorKit
import Observation

/// One search box's state, shared by every screen that finds a Food: the typed text, the
/// local results that answer it, and "Search more" on Open Food Facts.
@Observable
final class FoodSearchModel {
    var query: String
    private(set) var results = FoodSearchResults.empty
    /// The query `results` answer, so "no results" isn't shown for a query still being searched.
    private(set) var resultsQuery = ""
    var errorMessage: String?
    /// Bumped to search again for the same text, such as after a Custom food was made.
    private var generation = 0
    let searchMore: SearchMore
    @ObservationIgnored private let includesSavedMeals: Bool
    @ObservationIgnored private let excluded: FoodReference?

    /// `excluding` leaves one Food out of the results, such as the Recipe being edited, which
    /// can't be its own ingredient.
    init(
        query: String = "",
        includesSavedMeals: Bool = false,
        excluding excluded: FoodReference? = nil,
        searchMore: SearchMore = SearchMore()
    ) {
        self.query = query
        self.includesSavedMeals = includesSavedMeals
        self.excluded = excluded
        self.searchMore = searchMore
    }

    /// What the screen's search task runs for; changes on every keystroke and every `searchAgain()`.
    var request: SearchRequest {
        SearchRequest(query: query, generation: generation)
    }

    var isQueryBlank: Bool {
        query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var searchMorePhase: SearchMorePhase? {
        searchMore.phase(for: query)
    }

    /// Nothing to list: no local results and no "Search more" asked for this text.
    var isEmpty: Bool {
        results.isEmpty && searchMorePhase == nil
    }

    /// Below the local results once they answer the typed text. With no local results, the
    /// empty state offers the search until it has been asked for.
    var showsSearchMore: Bool {
        !isQueryBlank && resultsQuery == query && (!results.isEmpty || searchMorePhase != nil)
    }

    /// Searches the same text again, after the Foods it could find have changed.
    func searchAgain() {
        generation += 1
    }

    /// Runs only on press, never as the user types: Open Food Facts allows a few searches a minute.
    func searchOpenFoodFacts() {
        let query = query
        Task { await searchMore.search(query) }
    }

    /// Searches after a short pause in typing; a new keystroke cancels the pending search.
    /// Returns what it found, or `nil` when cancelled or failed.
    @discardableResult
    func run(_ search: FoodSearch) async -> FoodSearchResults? {
        let query = query
        do {
            try await Task.sleep(for: .milliseconds(120))
            var found = try await search.results(for: query)
            if !includesSavedMeals {
                found.savedMeals = []
            }
            if let excluded {
                found.history.removeAll { $0.reference == excluded }
            }
            results = found
            resultsQuery = query
            return found
        } catch is CancellationError {
            // The user typed again.
        } catch {
            errorMessage = error.localizedDescription
        }
        return nil
    }
}
