import Foundation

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
