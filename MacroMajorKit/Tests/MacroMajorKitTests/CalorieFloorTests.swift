import Foundation
import MacroMajorKit
import Testing

struct CalorieFloorTests {
    @Test func aTargetAboveTheFloorIsLeftAlone() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")

        let targets = try logbook.completeSetup(.worked)

        // 2209 kcal is above max(1200, 1780 resting).
        #expect(targets.macros.calories == 2209)
        let calorieTarget = try #require(try logbook.calorieTarget(for: SetupAnswers.worked.goal))
        #expect(!calorieTarget.isRaisedToFloor)
        #expect(calorieTarget.floor == 1780)
    }

    @Test func restingEnergyIsTheFloorWhenItIsAbove1200() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")
        var answers = SetupAnswers.worked
        answers.sex = .female
        answers.age = 45
        answers.height = Measurement(value: 165, unit: .centimeters)
        answers.weight = Measurement(value: 70, unit: .kilograms)
        answers.activityLevel = .sedentary

        let targets = try logbook.completeSetup(answers)

        // 1614.3 − 550 = 1064 kcal is under resting energy of 1345.25 → raised to 1346 kcal.
        // Protein 140 g; fat max(37.4, 42 floor) = 42 g; carbs (1346 − 560 − 378) ÷ 4 = 102 g.
        #expect(targets == Targets(calories: 1346, protein: 140, carbs: 102, fat: 42))
        #expect(answers.startingTargets() == targets)
        #expect(answers.startingCalorieTarget.isRaisedToFloor)
        #expect(try logbook.goal() == answers.goal)
        #expect(try logbook.calorieTarget(for: answers.goal)?.isRaisedToFloor == true)
    }

    @Test func twelveHundredIsTheFloorWhenRestingEnergyIsBelowIt() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")
        var answers = SetupAnswers.worked
        answers.sex = .female
        answers.age = 70
        answers.height = Measurement(value: 150, unit: .centimeters)
        answers.weight = Measurement(value: 45, unit: .kilograms)
        answers.activityLevel = .sedentary
        answers.goal = .maintain

        let targets = try logbook.completeSetup(answers)

        // Resting energy 876.5 kcal × 1.2 = 1052 kcal, under the 1,200 kcal minimum.
        // Protein 90 g; fat 25% of 1200 ÷ 9 = 33 g; carbs (1200 − 360 − 297) ÷ 4 = 135.75 → 136 g.
        #expect(targets == Targets(calories: 1200, protein: 90, carbs: 136, fat: 33))
        #expect(try logbook.calorieTarget(for: .maintain)?.floor == 1200)
    }

    @Test func aGoalChangeIsHeldAtTheFloorButKeptAsChosen() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")
        try logbook.completeSetup(.worked)
        let fast = Goal(.lose, weeklyRate: Measurement(value: 1, unit: .kilograms))

        let targets = try logbook.setGoal(fast)

        // 2759 − 1100 = 1659 kcal is under resting energy of 1780 kcal.
        #expect(targets.macros.calories == 1780)
        #expect(try logbook.goal() == fast)
        #expect(try logbook.calorieTarget(for: fast)?.isRaisedToFloor == true)
    }

    @Test func thereIsNoCalorieTargetBeforeSetup() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")

        #expect(try logbook.calorieTarget(for: .maintain) == nil)
    }
}
