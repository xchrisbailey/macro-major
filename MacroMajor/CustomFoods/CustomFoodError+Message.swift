import Foundation
import MacroMajorKit

extension CustomFoodError {
    /// What to tell the user when a Custom food can't be saved or found.
    var message: String {
        switch self {
        case .blankName:
            String(localized: "Give the food a name.")
        case .invalidNutrition:
            String(localized: "Enter calories and nutrients of zero or more.")
        case .invalidMeasure:
            String(localized: "Give each Measure a name and a weight above zero.")
        case .notFound:
            String(localized: "This Custom food was deleted.")
        case .invalidBarcode:
            String(localized: "A barcode is 8 to 14 digits.")
        }
    }
}
