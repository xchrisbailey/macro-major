import Foundation

public enum CustomFoodError: Error, Hashable, Sendable {
    /// A Custom food needs a name.
    case blankName
    /// Calories, Macros and the extra nutrients must be finite numbers of zero or more.
    case invalidNutrition
    /// Every Measure, including the serving, needs a name and a weight above zero.
    case invalidMeasure
    /// No Custom food with that id, or it was deleted.
    case notFound
    /// A barcode must be an 8 to 14 digit retail code.
    case invalidBarcode
}
