import Foundation
import GRDB

/// Credits for the third-party food data a Log entry can carry; English, like the column names.
enum ExportCredit: CaseIterable {
    case usda
    case openFoodFacts

    var text: String {
        switch self {
        case .usda:
            "Generic and branded food data: U.S. Department of Agriculture, Agricultural Research Service. FoodData Central. https://fdc.nal.usda.gov (public domain, CC0 1.0)."
        case .openFoodFacts:
            "Contains information from Open Food Facts (https://openfoodfacts.org), which is made available here under the Open Database License (ODbL)."
        }
    }
}
