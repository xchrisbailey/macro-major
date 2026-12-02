import Foundation
import MacroMajorKit

extension FoodSearchResults.FoodGroup.Kind {
    var title: LocalizedStringResource {
        switch self {
        case .history: "History"
        case .genericFoods: "Generic foods"
        case .brandedFoods: "Branded foods"
        }
    }

    /// Where the group's data comes from, shown under it with a link to Sources and Licenses.
    var credit: LocalizedStringResource? {
        switch self {
        case .history: nil
        case .genericFoods: "Generic foods from USDA FoodData Central."
        case .brandedFoods: "Branded foods from USDA FoodData Central."
        }
    }
}
