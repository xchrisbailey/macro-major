import Foundation
import MacroMajorKit

extension MacroSplit {
    /// Grams per kilogram expressed per unit of the user's body weight: per kg or per lb.
    static func perBodyWeightUnit(_ gramsPerKilogram: Double, in units: UnitSystem) -> Double {
        gramsPerKilogram * Measurement(value: 1, unit: units.bodyWeightUnit).converted(to: .kilograms).value
    }

    /// Back from grams per unit of the user's body weight to grams per kilogram.
    static func perKilogram(_ gramsPerUnit: Double, in units: UnitSystem) -> Double {
        gramsPerUnit / Measurement(value: 1, unit: units.bodyWeightUnit).converted(to: .kilograms).value
    }

    /// "Protein 2 g/kg · fat 25%, at least 0.6 g/kg", in the user's units.
    func summary(in units: UnitSystem) -> String {
        let number = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(0...2))
        let protein = Self.perBodyWeightUnit(proteinPerKilogram, in: units).formatted(number)
        let floor = Self.perBodyWeightUnit(fatFloorPerKilogram, in: units).formatted(number)
        let fat = fatShare.formatted(.percent.precision(.fractionLength(0...1)))
        let unit = String(localized: units.bodyWeightSymbol)
        return String(
            localized: "Protein \(protein) g/\(unit) · fat \(fat), at least \(floor) g/\(unit)",
            comment: "Macro split summary: protein grams per body-weight unit, fat share of calories, fat floor per body-weight unit"
        )
    }
}
