import Foundation
import GRDB
import MacroMajorKit

/// One row of `branded_food.csv` joined with its `food.csv` description.
struct BrandedRecord {
    let id: Int64
    let barcode: Barcode
    let publicationDate: String
    let description: String
    let brandName: String
    let brandOwner: String
    let serving: Measure?
    let isDiscontinued: Bool

    func isNewer(than other: BrandedRecord) -> Bool {
        (publicationDate, id) > (other.publicationDate, other.id)
    }
}
