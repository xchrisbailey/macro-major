import HealthKit
import MacroMajorKit

/// The nutrients written for each Log entry: energy and the Macros always, and fiber, sugar
/// and sodium where known.
nonisolated enum HealthNutrient: String, CaseIterable {
    // Raw values are part of the sync identifiers stored in Health; never rename them.
    case energy, protein, carbs, fat, fiber, sugar, sodium

    var type: HKQuantityType {
        switch self {
        case .energy: HKQuantityType(.dietaryEnergyConsumed)
        case .protein: HKQuantityType(.dietaryProtein)
        case .carbs: HKQuantityType(.dietaryCarbohydrates)
        case .fat: HKQuantityType(.dietaryFatTotal)
        case .fiber: HKQuantityType(.dietaryFiber)
        case .sugar: HKQuantityType(.dietarySugar)
        case .sodium: HKQuantityType(.dietarySodium)
        }
    }

    var unit: HKUnit {
        switch self {
        case .energy: .kilocalorie()
        case .sodium: .gramUnit(with: .milli)
        case .protein, .carbs, .fat, .fiber, .sugar: .gram()
        }
    }

    func value(in nutrition: Nutrition) -> Double? {
        switch self {
        case .energy: nutrition.macros.calories
        case .protein: nutrition.macros.protein
        case .carbs: nutrition.macros.carbs
        case .fat: nutrition.macros.fat
        case .fiber: nutrition.fiber
        case .sugar: nutrition.sugar
        case .sodium: nutrition.sodium
        }
    }

    func syncIdentifier(for entry: String) -> String {
        "\(entry).\(rawValue)"
    }
}
