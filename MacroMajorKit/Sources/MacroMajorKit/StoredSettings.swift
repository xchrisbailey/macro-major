import Foundation

// Stored forms of the setup settings, in plain metric numbers so the JSON doesn't depend
// on how Foundation encodes `Measurement`. Field names are stored; never rename them.

struct StoredSetup: Codable {
    /// The Day setup last ran.
    var day: String
    /// The Day Check-ins count from when it isn't `day`: setup ran again after a Check-in
    /// had learned the Expenditure, so the schedule carried on. Absent in older rows.
    var checkInStartDay: String?
    var sex: Sex
    var age: Int
    var heightCentimeters: Double
    var weightKilograms: Double
    var activityLevel: ActivityLevel

    init(day: Day, answers: SetupAnswers) {
        self.day = day.description
        sex = answers.sex
        age = answers.age
        heightCentimeters = answers.height.converted(to: .centimeters).value
        weightKilograms = answers.weight.converted(to: .kilograms).value
        activityLevel = answers.activityLevel
    }

    var weight: Measurement<UnitMass> { Measurement(value: weightKilograms, unit: .kilograms) }

    /// Resting energy for this profile at `bodyWeight`, which changes as the Trend weight does.
    func restingEnergy(at bodyWeight: Measurement<UnitMass>) -> Double {
        SetupAnswers(
            sex: sex,
            age: age,
            height: Measurement(value: heightCentimeters, unit: .centimeters),
            weight: bodyWeight,
            activityLevel: activityLevel,
            goal: .maintain,
            unitSystem: .metric
        ).restingEnergy
    }
}

struct StoredGoal: Codable {
    var direction: Goal.Direction
    var weeklyRateKilograms: Double

    init(_ goal: Goal) {
        direction = goal.direction
        weeklyRateKilograms = goal.weeklyRate.converted(to: .kilograms).value
    }

    var goal: Goal {
        Goal(direction, weeklyRate: Measurement(value: weeklyRateKilograms, unit: .kilograms))
    }
}
