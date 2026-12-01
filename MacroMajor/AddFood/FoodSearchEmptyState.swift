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

    private var isBlank: Bool {
        query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        if isBlank {
            ContentUnavailableView {
                Label("Search foods", systemImage: "magnifyingglass")
            } description: {
                if isGenericFoodsAvailable, isBrandedFoodsAvailable {
                    Text("Saved meals, foods you've logged and your Custom foods come first, then generic and branded foods from USDA FoodData Central.")
                } else if isGenericFoodsAvailable {
                    Text("Saved meals, foods you've logged and your Custom foods come first, then generic foods from USDA FoodData Central.")
                } else {
                    Text("Generic foods couldn't be loaded, so only foods you've logged and your Custom foods can be found.")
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
                Text("Check the spelling, or add it as a Custom food.")
            } actions: {
                Button("New Custom food", systemImage: "plus", action: onCreateCustomFood)
                    .buttonStyle(.borderedProminent)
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

#Preview("Dark") {
    FoodSearchEmptyState(query: "", resultsQuery: "", isEmpty: true, isGenericFoodsAvailable: false, onCreateCustomFood: {})
        .background(Colors.bg)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}
