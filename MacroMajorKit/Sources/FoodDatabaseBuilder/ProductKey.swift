import Foundation
import GRDB
import MacroMajorKit

struct ProductKey: Hashable {
    let product: String
    let brand: String
    let nutrition: Nutrition
}
