import Bedrock
import MacroMajorKit
import SwiftUI

/// Every result row in one group, doing what `pick` says when tapped. One kind of row serves
/// the whole group, chosen outside the ForEach so List can work out what each result makes
/// without running every row's body.
struct FoodSearchResultRows<Destination: Hashable>: View {
    let foods: [Food]
    let pick: FoodSearchPick<Destination>

    var body: some View {
        switch pick {
        case .push(let destination):
            ForEach(foods) { food in
                NavigationLink(value: destination(food)) {
                    FoodSearchRow(food: food)
                }
            }
        case .choose(let choose):
            ForEach(foods) { food in
                Button {
                    choose(food)
                } label: {
                    FoodSearchRow(food: food)
                }
            }
        }
    }
}
