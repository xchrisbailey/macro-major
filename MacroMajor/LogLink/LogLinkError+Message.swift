import Foundation
import MacroMajorKit

extension LogLinkError {
    /// What the alert says when a Log link can't be offered for logging.
    var message: String {
        switch self {
        case .notALogLink:
            String(localized: "This link isn't a Macro Major Log link.")
        case .invalidNumber(let nutrient):
            String(
                localized: "The link's \(nutrient.title) isn't a number of zero or more.",
                comment: "A Log link's nutrient value couldn't be read; the placeholder is its name, such as calories or protein."
            )
        case .invalidServings:
            String(localized: "The link's servings must be a number above zero.")
        case .invalidMeal(let meal):
            String(
                localized: "The link's meal, \(meal), isn't one Macro Major has.",
                comment: "A Log link's meal couldn't be read; the placeholder is the meal the link asked for."
            )
        case .invalidDay(let day):
            String(
                localized: "The link's day, \(day), isn't a date like 2026-12-01.",
                comment: "A Log link's day couldn't be read; the placeholder is the day the link asked for."
            )
        case .invalidFlag(let flag):
            String(
                localized: "The link's \(flag) must be true or false.",
                comment: "A Log link's true/false value couldn't be read; the placeholder is its name, such as estimated."
            )
        case .noNutrition:
            String(localized: "The link doesn't include any calories, macros or nutrients to log.")
        }
    }
}
