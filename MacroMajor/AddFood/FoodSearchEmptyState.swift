import Bedrock
import SwiftUI

/// What the search sheet shows before the user types, or when a query finds nothing.
struct FoodSearchEmptyState: View {
    let query: String
    /// The query the current results answer; differs from `query` while a search is pending.
    let resultsQuery: String
    let isEmpty: Bool
    let isGenericFoodsAvailable: Bool
    var isBrandedFoodsAvailable = false
    let onCreateCustomFood: () -> Void
    var onScanBarcode: (() -> Void)?
    /// Searches Open Food Facts for the query, offered when nothing on the phone matches.
    var onSearchMore: (() -> Void)?

    private var isBlank: Bool {
        query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        if isBlank {
            ContentUnavailableView {
                Label("Search foods", systemImage: "magnifyingglass")
            } description: {
                if isGenericFoodsAvailable, isBrandedFoodsAvailable {
                    Text("Saved meals, foods you've logged, your Custom foods and Recipes come first, then generic and branded foods from USDA FoodData Central.")
                } else if isGenericFoodsAvailable {
                    Text("Saved meals, foods you've logged, your Custom foods and Recipes come first, then generic foods from USDA FoodData Central.")
                } else {
                    Text("Generic foods couldn't be loaded, so only foods you've logged, your Custom foods and Recipes can be found.")
                }
            } actions: {
                // The toolbar is hidden while the search field is active, so offer scanning here too.
                if let onScanBarcode {
                    Button("Scan Barcode", systemImage: "barcode.viewfinder", action: onScanBarcode)
                        .buttonStyle(.bordered)
                }
            }
        } else if isEmpty && resultsQuery == query {
            ContentUnavailableView {
                Label("No results", systemImage: "magnifyingglass")
            } description: {
                if onSearchMore != nil {
                    Text("Nothing on your phone matches. Search Open Food Facts, or add it as a Custom food.")
                } else {
                    Text("Check the spelling, or add it as a Custom food.")
                }
            } actions: {
                if let onSearchMore {
                    Button("Search Open Food Facts", systemImage: "globe", action: onSearchMore)
                        .buttonStyle(.borderedProminent)
                    Button("New Custom food", systemImage: "plus", action: onCreateCustomFood)
                        .buttonStyle(.bordered)
                } else {
                    Button("New Custom food", systemImage: "plus", action: onCreateCustomFood)
                        .buttonStyle(.borderedProminent)
                }
            }
        }
    }
}

#Preview("Light") {
    FoodSearchEmptyState(query: "", resultsQuery: "", isEmpty: true, isGenericFoodsAvailable: true, isBrandedFoodsAvailable: true, onCreateCustomFood: {}, onScanBarcode: {})
        .background(Colors.bg)
        .bedrockFontSet(.katagami)
}

#Preview("No results") {
    FoodSearchEmptyState(query: "grandma's lasagne", resultsQuery: "grandma's lasagne", isEmpty: true, isGenericFoodsAvailable: true, onCreateCustomFood: {})
        .background(Colors.bg)
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}

#Preview("No results, Search more") {
    FoodSearchEmptyState(
        query: "chobani flip",
        resultsQuery: "chobani flip",
        isEmpty: true,
        isGenericFoodsAvailable: true,
        onCreateCustomFood: {},
        onSearchMore: {}
    )
    .background(Colors.bg)
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}

#Preview("Dark") {
    FoodSearchEmptyState(query: "", resultsQuery: "", isEmpty: true, isGenericFoodsAvailable: false, onCreateCustomFood: {})
        .background(Colors.bg)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}
