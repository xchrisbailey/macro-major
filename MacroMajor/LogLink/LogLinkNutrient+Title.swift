import Foundation
import MacroMajorKit

extension LogLink.Nutrient {
    /// The nutrient's name as a person reads it in an alert or a field.
    nonisolated var title: LocalizedStringResource {
        switch self {
        case .calories: "Calories"
        case .protein: "Protein"
        case .carbs: "Carbs"
        case .fat: "Fat"
        case .fiber: "Fiber"
        case .sugar: "Sugar"
        case .sodium: "Sodium"
        case .saturatedFat: "Saturated fat"
        }
    }
}
