import Foundation
import MacroMajorKit

extension Sex {
    var title: LocalizedStringResource {
        switch self {
        case .female: "Female"
        case .male: "Male"
        }
    }
}
