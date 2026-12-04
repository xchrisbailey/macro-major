import Foundation
import GRDB

package struct GenericMeasureRow: Codable, FetchableRecord, PersistableRecord, Sendable {
    package static let databaseTableName = "measure"

    package var foodId: Int64
    package var position: Int
    package var name: String
    package var grams: Double

    package init(foodId: Int64, position: Int, name: String, grams: Double) {
        self.foodId = foodId
        self.position = position
        self.name = name
        self.grams = grams
    }
}
