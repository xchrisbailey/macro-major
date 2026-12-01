import Foundation
import MacroMajorKit

extension Meal {
    /// The Meal a sentence most likely describes at this time of day; the user can change it.
    static func suggested(at date: Date, calendar: Calendar) -> Meal {
        switch calendar.component(.hour, from: date) {
        case 4..<11: .breakfast
        case 11..<16: .lunch
        case 16..<21: .dinner
        default: .snacks
        }
    }
}
