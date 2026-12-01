import Bedrock
import SwiftUI

/// What the search sheet shows before the user types, or when a query finds nothing.
struct FoodSearchEmptyState: View {
    let query: String
    /// The query the current results answer; differs from `query` while a search is pending.
    let resultsQuery: String
    let isEmpty: Bool
    let isGenericFoodsAvailable: Bool

    private var isBlank: Bool {
        query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        if isBlank {
            ContentUnavailableView {
                Label("Search foods", systemImage: "magnifyingglass")
            } description: {
                if isGenericFoodsAvailable {
                    Text("Saved meals and foods you've logged come first, then generic foods from USDA FoodData Central.")
                } else {
                    Text("Generic foods couldn't be loaded, so only foods you've logged can be found.")
                }
            }
        } else if isEmpty && resultsQuery == query {
            ContentUnavailableView.search
        }
    }
}

#Preview("Light") {
    FoodSearchEmptyState(query: "", resultsQuery: "", isEmpty: true, isGenericFoodsAvailable: true)
        .background(Colors.bg)
        .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    FoodSearchEmptyState(query: "", resultsQuery: "", isEmpty: true, isGenericFoodsAvailable: false)
        .background(Colors.bg)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}
