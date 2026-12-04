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
    func summary(in units: UnitSystem) -> LocalizedStringResource {
        let number = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(0...2))
        let protein = Self.perBodyWeightUnit(proteinPerKilogram, in: units)
        let floor = Self.perBodyWeightUnit(fatFloorPerKilogram, in: units)
        let unit = units.bodyWeightSymbol
        return LocalizedStringResource(
            "Protein \(protein, format: number) g/\(unit) · fat \(fatShare, format: .percent.precision(.fractionLength(0...1))), at least \(floor, format: number) g/\(unit)",
            comment: "Macro split summary: protein grams per body-weight unit, fat share of calories, fat floor per body-weight unit"
        )
    }
}
