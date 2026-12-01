import Foundation
import MacroMajorKit

extension TextLogItem {
    /// The item as the user wrote it, such as "1 slice sourdough bread, toasted".
    var written: String {
        let quantity = quantity.formatted(.portionCount)
        let amount = unit.isEmpty ? quantity : "\(quantity) \(unit)"
        let food = preparation.isEmpty ? name : "\(name), \(preparation)"
        return "\(amount) \(food)"
    }
}
