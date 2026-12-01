import Foundation
import MacroMajorKit

/// A Portion as the user logged it: "150 g", "2 oz" or "1.5 cup, chopped".
struct PortionFormatStyle: FormatStyle {
    func format(_ portion: Portion) -> String {
        switch portion {
        case .grams(let grams):
            grams.grams.formatted(.grams)
        case .ounces(let ounces):
            ounces.ounces.formatted(.ounces)
        case .measure(let measure, let count):
            String(
                localized: "\(count.formatted(.portionCount)) \(measure.name)",
                comment: "A count of a household measure, such as \"1.5 cup, chopped\". The measure name comes from USDA data."
            )
        }
    }
}

extension FormatStyle where Self == PortionFormatStyle {
    static var portion: Self { PortionFormatStyle() }
}

extension FormatStyle where Self == FloatingPointFormatStyle<Double> {
    /// A count of a Measure or ounces: up to two decimals, so "0.25" and "1.5" read as typed.
    static var portionCount: Self {
        .number.precision(.fractionLength(0...2))
    }
}
