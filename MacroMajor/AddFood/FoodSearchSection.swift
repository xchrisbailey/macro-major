import Bedrock
import MacroMajorKit
import SwiftUI

/// One group of search results, such as History or Generic foods; hidden when empty. Each
/// row does what `pick` says: push a screen for the Food or hand it back.
struct FoodSearchSection<Destination: Hashable>: View {
    let title: LocalizedStringResource
    let foods: [Food]
    /// Where the group's data comes from, with a link to the Sources and Licenses screen;
    /// the stack must register `attributionDestinations()`.
    var credit: LocalizedStringResource?
    let pick: FoodSearchPick<Destination>

    var body: some View {
        if !foods.isEmpty {
            Section {
                ForEach(foods) { food in
                    row(for: food)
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

    @ViewBuilder
    private func row(for food: Food) -> some View {
        switch pick {
        case .push(let destination):
            NavigationLink(value: destination(food)) {
                FoodSearchRow(food: food)
            }
        case .choose(let choose):
            Button {
                choose(food)
            } label: {
                FoodSearchRow(food: food)
            }
        }
    }
}

extension FoodSearchSection {
    init(group: FoodSearchResults.FoodGroup, pick: FoodSearchPick<Destination>) {
        self.init(title: group.kind.title, foods: group.foods, credit: group.kind.credit, pick: pick)
    }
}

#Preview("Light") {
    NavigationStack {
        List {
            FoodSearchSection(title: "Generic foods", foods: [.previewHummus, .previewBanana], credit: "Generic foods from USDA FoodData Central.", pick: .pushFood)
            FoodSearchSection(title: "Branded foods", foods: [.previewGreekYogurt], credit: "Branded foods from USDA FoodData Central.", pick: .pushFood)
        }
        .attributionDestinations()
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    NavigationStack {
        List {
            FoodSearchSection(title: "History", foods: [.previewBanana], pick: .chooseFood { _ in })
            FoodSearchSection(
                title: "Branded foods",
                foods: [.previewGreekYogurt, .previewPeanutButter],
                credit: "Branded foods from USDA FoodData Central.",
                pick: .chooseFood { _ in }
            )
        }
        .attributionDestinations()
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
