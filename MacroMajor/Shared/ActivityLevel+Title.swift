import Foundation
import MacroMajorKit

extension ActivityLevel {
    var title: LocalizedStringResource {
        switch self {
        case .sedentary: "Sedentary"
        case .lightlyActive: "Lightly active"
        case .moderatelyActive: "Moderately active"
        case .veryActive: "Very active"
        case .extremelyActive: "Extremely active"
        }
    }

    var detail: LocalizedStringResource {
        switch self {
        case .sedentary: "Desk job, little exercise"
        case .lightlyActive: "Exercise 1 to 3 days a week"
        case .moderatelyActive: "Exercise 3 to 5 days a week"
        case .veryActive: "Hard exercise 6 or 7 days a week"
        case .extremelyActive: "Physical job plus training"
        }
    }
}
