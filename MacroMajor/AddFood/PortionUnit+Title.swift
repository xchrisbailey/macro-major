import Foundation
import MacroMajorKit

extension PortionUnit {
    /// The unit's name in the unit picker; a Measure shows the weight of one.
    var title: LocalizedStringResource {
        switch self {
        case .grams:
            "Grams"
        case .ounces:
            "Ounces"
        case .measure(let measure):
            LocalizedStringResource(
                "\(measure.name.capitalizedFirstLetter) (\(measure.grams.grams, format: .grams))",
                comment: "A household measure and the weight of one, such as \"Cup, chopped (76 g)\"."
            )
        }
    }

    /// The unit the Portion screen starts in: a Custom food's or Recipe's serving or first
    /// Measure, since the user described it that way, and a Branded food's package serving,
    /// since that's what its label counts in; grams for everything else.
    static func starting(for food: Food) -> PortionUnit {
        guard [.custom, .recipe, .branded].contains(food.source), let measure = food.measures.first else { return .grams }
        return .measure(measure)
    }

    /// The amount the Portion screen starts at for this unit.
    var defaultAmount: Double {
        switch self {
        case .grams: 100
        case .ounces, .measure: 1
        }
    }
}

private extension String {
    /// USDA writes Measures in lower case ("cup, chopped"); a picker reads better starting
    /// with a capital, without title-casing every word.
    var capitalizedFirstLetter: String {
        prefix(1).localizedUppercase + dropFirst()
    }
}
