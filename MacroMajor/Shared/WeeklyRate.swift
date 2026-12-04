import Foundation
import MacroMajorKit

/// The weekly rates offered for losing or gaining, in round numbers of the user's units.
enum WeeklyRate {
    /// Kilograms a week, so a rate chosen in pounds stays the same rate when units change.
    static func options(for units: UnitSystem, including current: Measurement<UnitMass>) -> [Measurement<UnitMass>] {
        let presets: [Measurement<UnitMass>] = switch units {
        case .metric: [0.25, 0.5, 0.75, 1].map { Measurement(value: $0, unit: .kilograms) }
        case .imperial: [0.5, 1, 1.5, 2].map { Measurement(value: $0, unit: .pounds).converted(to: .kilograms) }
        }
        let current = current.converted(to: .kilograms)
        guard current.value > 0 else { return presets }
        // The current rate is offered exactly as stored, so the picker can match it: in place
        // of a preset it rounds to after converting units, or as an extra option when it was
        // chosen in the other units.
        if let index = presets.firstIndex(where: { abs($0.value - current.value) < 0.001 }) {
            var options = presets
            options[index] = current
            return options
        }
        return (presets + [current]).sorted { $0.value < $1.value }
    }

    /// The rate offered when the user first picks lose or gain.
    static func standard(for units: UnitSystem) -> Measurement<UnitMass> {
        switch units {
        case .metric: Measurement(value: 0.5, unit: .kilograms)
        case .imperial: Measurement(value: 1, unit: .pounds).converted(to: .kilograms)
        }
    }
}

extension FormatStyle where Self == Measurement<UnitMass>.FormatStyle {
    static var weeklyRate: Self {
        .measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(0...2)))
    }
}
