import Bedrock
import MacroMajorKit
import SwiftUI

/// The Food results every search screen lists, in order: each result group with its credit,
/// the note while Branded foods aren't on the phone, then "Search more" on Open Food Facts.
/// Saved meals aren't included; only the Add food search lists them.
struct FoodSearchResultsSections<Destination: Hashable>: View {
    let model: FoodSearchModel
    let brandedFoods: BrandedFoodsState
    let pick: FoodSearchPick<Destination>

    var body: some View {
        ForEach(model.results.foodGroups) { group in
            FoodSearchSection(group: group, pick: pick)
        }
        if !model.results.isEmpty {
            BrandedFoodsPendingSection(state: brandedFoods)
        }
        if model.showsSearchMore {
            SearchMoreSection(query: model.query, phase: model.searchMorePhase, pick: pick, onSearch: model.searchOpenFoodFacts)
        }
    }
}

#Preview("Light") {
    let logbook = Logbook.preview()
    let model = FoodSearchModel(query: "banana")
    NavigationStack {
        List {
            FoodSearchResultsSections(model: model, brandedFoods: .downloading(fractionCompleted: 0.4), pick: .pushFood)
        }
        .scrollContentBackground(.hidden)
        .background(Colors.bg)
        .attributionDestinations()
        .task { await model.run(.preview(logbook: logbook)) }
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    let model = FoodSearchModel(query: "yogurt")
    NavigationStack {
        List {
            FoodSearchResultsSections(model: model, brandedFoods: .notDownloaded, pick: .chooseFood { _ in })
        }
        .scrollContentBackground(.hidden)
        .background(Colors.bg)
        .attributionDestinations()
        .task { await model.run(.preview(logbook: logbook)) }
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
