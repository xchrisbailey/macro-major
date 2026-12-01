import Foundation
import MacroMajorKit

extension UnitSystem {
    /// The units choice as offered in setup and settings.
    var systemTitle: LocalizedStringResource {
        switch self {
        case .metric: "Metric"
        case .imperial: "Imperial"
        }
    }
}

extension Measurement<UnitLength> {
    /// Whole centimetres, or feet and whole inches.
    func formattedHeight(in units: UnitSystem) -> String {
        let style = Measurement<UnitLength>.FormatStyle(
            width: .abbreviated,
            usage: .asProvided,
            numberFormatStyle: .number.precision(.fractionLength(0))
        )
        switch units {
        case .metric:
            return converted(to: .centimeters).formatted(style)
        case .imperial:
            let parts = FeetAndInches(self)
            let feet = Measurement(value: Double(parts.feet), unit: UnitLength.feet).formatted(style)
            let inches = Measurement(value: Double(parts.inches), unit: UnitLength.inches).formatted(style)
            return String(localized: "\(feet) \(inches)", comment: "A height in feet then inches, such as 5 ft 11 in")
        }
    }
}
