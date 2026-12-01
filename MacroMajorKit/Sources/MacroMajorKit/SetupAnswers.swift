import Foundation

/// What the setup calculator asks: enough for Mifflin-St Jeor, plus the Goal and units.
public struct SetupAnswers: Hashable, Sendable {
    public var sex: Sex
    /// Age in whole years.
    public var age: Int
    public var height: Measurement<UnitLength>
    public var weight: Measurement<UnitMass>
    public var activityLevel: ActivityLevel
    public var goal: Goal
    public var unitSystem: UnitSystem

    public init(
        sex: Sex,
        age: Int,
        height: Measurement<UnitLength>,
        weight: Measurement<UnitMass>,
        activityLevel: ActivityLevel,
        goal: Goal,
        unitSystem: UnitSystem
    ) {
        self.sex = sex
        self.age = age
        self.height = height
        self.weight = weight
        self.activityLevel = activityLevel
        self.goal = goal
        self.unitSystem = unitSystem
    }

    /// Resting energy from Mifflin-St Jeor (1990), in kcal a day.
    public var restingEnergy: Double {
        let base = 10 * weight.converted(to: .kilograms).value
            + 6.25 * height.converted(to: .centimeters).value
            - 5 * Double(age)
        switch sex {
        case .male: return base + 5
        case .female: return base - 161
        }
    }

    /// Starting Expenditure: resting energy times the activity factor, in kcal a day.
    public var startingExpenditure: Double {
        restingEnergy * activityLevel.factor
    }

    /// Starting Expenditure plus the Goal's daily change, held at the calorie floor.
    public var startingCalorieTarget: CalorieTarget {
        CalorieTarget(proposed: startingExpenditure + goal.dailyEnergyChange, restingEnergy: restingEnergy)
    }

    /// Starting Targets from these answers, with `macroSplit` and protein and the fat floor
    /// based on the weight given here.
    public func startingTargets(macroSplit: MacroSplit = .default) -> Targets {
        macroSplit.targets(calories: startingCalorieTarget.calories, bodyWeight: weight)
    }
}
