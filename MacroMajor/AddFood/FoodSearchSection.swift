import Bedrock
import MacroMajorKit
import SwiftUI

/// One group of search results, such as History or Generic foods; hidden when empty. Each
/// row pushes `destination(food)`, the Food itself unless the stack routes differently.
struct FoodSearchSection<Destination: Hashable>: View {
    let title: LocalizedStringResource
    let foods: [Food]
    /// Where the group's data comes from, with a link to the Sources and Licenses screen;
    /// the stack must register `attributionDestinations()`.
    var credit: LocalizedStringResource?
    let destination: (Food) -> Destination

    var body: some View {
        if !foods.isEmpty {
            Section {
                ForEach(foods) { food in
                    NavigationLink(value: destination(food)) {
                        FoodSearchRow(food: food)
                    }
                }
            } header: {
                Text(title)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            } footer: {
                if let credit {
                    VStack(alignment: .leading, spacing: Space.s0) {
                        Text(credit)
                            .foregroundStyle(Colors.textMuted)
                        // Caption text alone is far shorter than the 44 pt minimum tap target.
                        NavigationLink("Sources and Licenses", value: AttributionRoute.sources)
                            .frame(minHeight: Space.s12)
                            .contentShape(.rect)
                    }
                    .bedrockType(.caption)
                }
            }
            .listRowBackground(Colors.bgSurface)
        }
    }
}

extension FoodSearchSection where Destination == Food {
    init(title: LocalizedStringResource, foods: [Food], credit: LocalizedStringResource? = nil) {
        self.init(title: title, foods: foods, credit: credit) { $0 }
    }
}

#Preview("Light") {
    NavigationStack {
        List {
            FoodSearchSection(title: "Generic foods", foods: [.previewHummus, .previewBanana], credit: "Generic foods from USDA FoodData Central.")
            FoodSearchSection(title: "Branded foods", foods: [.previewGreekYogurt], credit: "Branded foods from USDA FoodData Central.")
        }
        .attributionDestinations()
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    NavigationStack {
        List {
            FoodSearchSection(title: "History", foods: [.previewBanana])
            FoodSearchSection(
                title: "Branded foods",
                foods: [.previewGreekYogurt, .previewPeanutButter],
                credit: "Branded foods from USDA FoodData Central."
            )
        }
        .attributionDestinations()
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
