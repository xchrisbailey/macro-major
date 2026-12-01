import Foundation
import MacroMajorKit
import Testing

struct GoalTests {
    @Test func changingTheGoalSetsTargetsFromTodayStraightAway() throws {
        let clock = TestClock("2026-12-01T09:00:00-05:00")
        let logbook = try Logbook.fixture(clock: clock)
        let setupDay = logbook.today
        let setupTargets = try logbook.completeSetup(.worked)
        clock.set("2026-12-08T09:00:00-05:00")

        let targets = try logbook.setGoal(.maintain)

        // Maintaining at the 2759 kcal Expenditure: fat 25% ÷ 9 = 76.6 → 77 g;
        // carbs (2759 − 640 − 693) ÷ 4 = 356.5 → 357 g (rounded half away from zero).
        let expected = Targets(calories: 2759, protein: 160, carbs: 357, fat: 77)
        #expect(targets == expected)
        #expect(try logbook.targets(on: logbook.today) == expected)
        #expect(try logbook.targets(on: setupDay) == setupTargets)
        #expect(try logbook.goal() == .maintain)
        #expect(try logbook.expenditure() == 2759)
    }

    @Test func aFasterRateMovesCaloriesByItsEnergy() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")
        try logbook.completeSetup(.worked)

        let targets = try logbook.setGoal(Goal(.lose, weeklyRate: Measurement(value: 0.75, unit: .kilograms)))

        // 0.75 kg × 7,700 ÷ 7 = 825 kcal under 2759.
        #expect(targets.macros.calories == 1934)
    }

    @Test func theGoalCantFollowExpenditureBeforeSetup() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")
        try logbook.skipSetup()

        #expect(throws: LogbookError.expenditureUnknown) { try logbook.setGoal(.maintain) }
        #expect(try logbook.goal() == nil)
    }

    @Test func losingOrGainingNeedsARate() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")
        try logbook.completeSetup(.worked)

        #expect(throws: LogbookError.invalidGoal) { try logbook.setGoal(Goal(.gain)) }
        #expect(try logbook.goal() == SetupAnswers.worked.goal)
    }

    @Test func maintainingIgnoresAnyRate() {
        #expect(Goal(.maintain, weeklyRate: Measurement(value: 0.5, unit: .kilograms)) == .maintain)
        #expect(Goal(.maintain, weeklyRate: Measurement(value: 0.5, unit: .kilograms)).dailyEnergyChange == 0)
    }
}
