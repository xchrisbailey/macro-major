import Foundation
import MacroMajorKit

extension UnitSystem {
    var title: LocalizedStringResource {
        switch self {
        case .metric: "Kilograms"
        case .imperial: "Pounds"
        }
    }

    var bodyWeightSymbol: LocalizedStringResource {
        switch self {
        case .metric: "kg"
        case .imperial: "lb"
        }
    }
}

extension Measurement<UnitMass> {
    /// This weight in the user's units, for display and editing.
    func bodyWeight(in units: UnitSystem) -> Measurement<UnitMass> {
        converted(to: units.bodyWeightUnit)
    }
}

// Shown as converted, never re-converted to the locale's preferred unit, and always with one
// decimal so weights line up in a column.
extension FormatStyle where Self == Measurement<UnitMass>.FormatStyle {
    static var bodyWeight: Self {
        .measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(1)))
    }

    static var bodyWeightChange: Self {
        .measurement(
            width: .abbreviated,
            usage: .asProvided,
            numberFormatStyle: .number.precision(.fractionLength(1)).sign(strategy: .always(includingZero: false))
        )
    }
}
