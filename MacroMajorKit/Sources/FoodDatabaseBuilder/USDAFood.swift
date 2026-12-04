import Foundation
import GRDB
import MacroMajorKit

/// One Food as read from a USDA release, before it's written.
struct USDAFood {
    let id: Int64
    let name: String
    let publicationDate: String
    /// `nil` when calories or one of protein, carbs and fat is missing.
    let nutrition: Nutrition?
    let measures: [Measure]

    func borrowingMeasures(of other: USDAFood) -> USDAFood {
        USDAFood(id: id, name: name, publicationDate: publicationDate, nutrition: nutrition, measures: other.measures)
    }
}
