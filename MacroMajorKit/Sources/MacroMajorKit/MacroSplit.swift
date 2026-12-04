import Foundation

/// The rules that turn a calorie target into grams: protein per kilogram of body weight,
/// fat as a share of calories with a per-kilogram floor, and carbs as the remainder.
public struct MacroSplit: Hashable, Codable, Sendable {
    public var proteinPerKilogram: Double
    /// Fat's share of calories, from 0 to under 1.
    public var fatShare: Double
    public var fatFloorPerKilogram: Double

    public init(proteinPerKilogram: Double, fatShare: Double, fatFloorPerKilogram: Double) {
        self.proteinPerKilogram = proteinPerKilogram
        self.fatShare = fatShare
        self.fatFloorPerKilogram = fatFloorPerKilogram
    }

    public static let `default` = MacroSplit(proteinPerKilogram: 2.0, fatShare: 0.25, fatFloorPerKilogram: 0.6)

    static let kilocaloriesPerGramOfProtein = 4.0
    static let kilocaloriesPerGramOfCarbs = 4.0
    static let kilocaloriesPerGramOfFat = 9.0

    /// Targets for `calories` at `bodyWeight`, rounded to whole kcal and grams. Carbs take
    /// whatever protein and fat leave, and never go below zero.
    public func targets(calories: Double, bodyWeight: Measurement<UnitMass>) -> Targets {
        let kilograms = bodyWeight.converted(to: .kilograms).value
        let calories = calories.rounded()
        let protein = (proteinPerKilogram * kilograms).rounded()
        let fat = max(fatShare * calories / Self.kilocaloriesPerGramOfFat, fatFloorPerKilogram * kilograms).rounded()
        let remaining = calories - protein * Self.kilocaloriesPerGramOfProtein - fat * Self.kilocaloriesPerGramOfFat
        let carbs = max(0, remaining / Self.kilocaloriesPerGramOfCarbs).rounded()
        return Targets(calories: calories, protein: protein, carbs: carbs, fat: fat)
    }

    var isValid: Bool {
        [proteinPerKilogram, fatShare, fatFloorPerKilogram].allSatisfy { $0.isFinite && $0 >= 0 } && fatShare < 1
    }
}
