import Foundation
import MacroMajorKit

extension FoodSource {
    /// Where the data came from, as credited to the user.
    var title: LocalizedStringResource {
        switch self {
        case .generic: "USDA FoodData Central"
        case .branded: "USDA FoodData Central"
        case .openFoodFacts: "Open Food Facts"
        case .custom: "your Custom food"
        case .recipe: "your Recipe"
        }
    }
}
