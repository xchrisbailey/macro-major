import Bedrock
import MacroMajorKit
import SwiftUI

/// One Food in the search results, doing what `pick` says when tapped.
struct FoodSearchResultRow<Destination: Hashable>: View {
    let food: Food
    let pick: FoodSearchPick<Destination>

    var body: some View {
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

#Preview("Light") {
    NavigationStack {
        List {
            FoodSearchResultRow(food: .previewBanana, pick: .pushFood)
            FoodSearchResultRow(food: .previewGreekYogurt, pick: .chooseFood { _ in })
        }
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    NavigationStack {
        List {
            FoodSearchResultRow(food: .previewHummus, pick: .pushFood)
        }
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
