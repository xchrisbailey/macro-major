import Foundation
import MacroMajorKit

extension Goal.Direction {
    var title: LocalizedStringResource {
        switch self {
        case .lose: "Lose"
        case .maintain: "Maintain"
        case .gain: "Gain"
        }
    }
}
