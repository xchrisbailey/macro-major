import Foundation
import GRDB

/// A stored Food row with its Measures.
struct StoredFoodInfo: Decodable, FetchableRecord {
    var storedFood: StoredFoodRow
    var measures: [StoredFoodMeasureRow]

    func customFood() throws -> CustomFood {
        try storedFood.customFood(measures: measures)
    }

    func openFoodFactsProduct() throws -> OpenFoodFactsProduct {
        try storedFood.openFoodFactsProduct(measures: measures)
    }
}
