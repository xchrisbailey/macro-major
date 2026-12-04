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
        // A fixed Section per group, rather than a ForEach over the groups: List can't tell how
        // many views a Section of rows makes without running its body, so iterating groups is
        // always the slow path.
        section(for: .history)
        section(for: .genericFoods)
        section(for: .brandedFoods)
        if !model.results.isEmpty {
            BrandedFoodsPendingSection(state: brandedFoods)
        }
        if model.showsSearchMore {
            SearchMoreSection(query: model.query, phase: model.searchMorePhase, pick: pick, onSearch: model.searchOpenFoodFacts)
        }
    }

    @ViewBuilder
    private func section(for kind: FoodSearchResults.FoodGroup.Kind) -> some View {
        if let group = model.results.foodGroups.first(where: { $0.kind == kind }) {
            FoodSearchSection(group: group, pick: pick)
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
