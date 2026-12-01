import Foundation
import MacroMajorKit
import Observation

/// "Search more" for one search box: sends a query to Open Food Facts only when the user
/// presses the button, never as they type, and remembers how the last request went.
@Observable
final class SearchMore {
    /// The trimmed query last sent, which `phase` answers.
    private var query: String?
    private var phase: SearchMorePhase?
    @ObservationIgnored private let openFoodFacts: OpenFoodFactsClient

    init(openFoodFacts: OpenFoodFactsClient = .app) {
        self.openFoodFacts = openFoodFacts
    }

    /// How "Search more" went for the search box's current text; `nil` until the user asks.
    func phase(for query: String) -> SearchMorePhase? {
        Self.trimmed(query) == self.query ? phase : nil
    }

    func search(_ query: String) async {
        let query = Self.trimmed(query)
        guard !query.isEmpty, phase(for: query) != .searching else { return }
        self.query = query
        phase = .searching
        let outcome: SearchMorePhase
        do {
            outcome = .found(try await openFoodFacts.products(matching: query))
        } catch {
            outcome = .failed(SearchMoreFailure(error))
        }
        // The user may have asked about other text in the meantime.
        if self.query == query { phase = outcome }
    }

    private static func trimmed(_ query: String) -> String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
