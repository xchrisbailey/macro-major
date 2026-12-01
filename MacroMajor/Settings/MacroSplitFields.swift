import Foundation
import MacroMajorKit

/// A Macro split as shown in its form: protein and the fat floor per kg or lb, rounded to
/// two decimals, and fat as a percentage.
struct MacroSplitFields: Equatable {
    var protein: Double?
    var fatPercent: Double?
    var fatFloor: Double?

    init(_ split: MacroSplit, units: UnitSystem) {
        protein = Self.rounded(MacroSplit.perBodyWeightUnit(split.proteinPerKilogram, in: units))
        fatPercent = Self.rounded(split.fatShare * 100)
        fatFloor = Self.rounded(MacroSplit.perBodyWeightUnit(split.fatFloorPerKilogram, in: units))
    }

    var isComplete: Bool { protein != nil && fatPercent != nil && fatFloor != nil }

    /// The split these fields describe. A field still showing the value of one of
    /// `unchanged` keeps that exact value, so rounding in pounds never nudges a split
    /// nobody edited.
    func split(in units: UnitSystem, keeping unchanged: [MacroSplit]) -> MacroSplit? {
        guard let protein, let fatPercent, let fatFloor else { return nil }
        let shown = unchanged.map { ($0, MacroSplitFields($0, units: units)) }
        return MacroSplit(
            proteinPerKilogram: shown.first { $0.1.protein == protein }?.0.proteinPerKilogram
                ?? MacroSplit.perKilogram(protein, in: units),
            fatShare: shown.first { $0.1.fatPercent == fatPercent }?.0.fatShare ?? fatPercent / 100,
            fatFloorPerKilogram: shown.first { $0.1.fatFloor == fatFloor }?.0.fatFloorPerKilogram
                ?? MacroSplit.perKilogram(fatFloor, in: units)
        )
    }

    private static func rounded(_ value: Double) -> Double {
        (value * 100).rounded() / 100
    }
}
