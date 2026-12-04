import Foundation
import MacroMajorKit
import Testing

extension SetupAnswers {
    /// 30, 180 cm, 80 kg, moderately active, male formula, losing 0.5 kg a week.
    static let worked = SetupAnswers(
        sex: .male,
        age: 30,
        height: Measurement(value: 180, unit: .centimeters),
        weight: Measurement(value: 80, unit: .kilograms),
        activityLevel: .moderatelyActive,
        goal: Goal(.lose, weeklyRate: Measurement(value: 0.5, unit: .kilograms)),
        unitSystem: .metric
    )
}

struct SetupTests {
    @Test func setupStartsExpenditureFromMifflinStJeorTimesActivity() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")

        try logbook.completeSetup(.worked)

        // 10 × 80 + 6.25 × 180 − 5 × 30 + 5 = 1780 kcal, × 1.55 = 2759 kcal.
        #expect(try logbook.expenditure() == 2759)
    }

    @Test func setupTargetsAreExpenditureLessTheGoalsWeeklyRateSplitIntoMacros() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")

        let targets = try logbook.completeSetup(.worked)

        // 0.5 kg a week × 7,700 kcal ÷ 7 = 550 kcal a day under 2759.
        // Protein 2.0 × 80 = 160 g; fat 25% of 2209 ÷ 9 = 61 g; carbs (2209 − 640 − 549) ÷ 4 = 255 g.
        let expected = Targets(calories: 2209, protein: 160, carbs: 255, fat: 61)
        #expect(targets == expected)
        #expect(try logbook.targets(on: logbook.today) == expected)
    }
}

extension SetupTests {
    @Test func theFemaleFormulaSubtracts161AndMaintainingKeepsExpenditure() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")
        var answers = SetupAnswers.worked
        answers.sex = .female
        answers.age = 45
        answers.height = Measurement(value: 165, unit: .centimeters)
        answers.weight = Measurement(value: 70, unit: .kilograms)
        answers.activityLevel = .sedentary
        answers.goal = .maintain

        let targets = try logbook.completeSetup(answers)

        // 10 × 70 + 6.25 × 165 − 5 × 45 − 161 = 1345.25 kcal, × 1.2 = 1614.3 → 1614 kcal.
        // Protein 140 g; fat 25% of 1614 ÷ 9 = 44.8 → 45 g (above the 42 g floor);
        // carbs (1614 − 560 − 405) ÷ 4 = 162.25 → 162 g.
        #expect(try logbook.expenditure() == 1614)
        #expect(targets == Targets(calories: 1614, protein: 140, carbs: 162, fat: 45))
    }

    @Test func gainingAddsTheWeeklyRatesEnergy() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")
        var answers = SetupAnswers.worked
        answers.goal = Goal(.gain, weeklyRate: Measurement(value: 0.25, unit: .kilograms))

        let targets = try logbook.completeSetup(answers)

        // 0.25 kg × 7,700 ÷ 7 = 275 kcal over 2759.
        #expect(targets.macros.calories == 3034)
    }

    @Test func imperialAnswersGiveTheSameExpenditureAndSaveTheUnitsChoice() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")
        var answers = SetupAnswers.worked
        // 6 ft 1 in and 176 lb are 185.42 cm and 79.83 kg.
        answers.height = Measurement(value: 73, unit: .inches)
        answers.weight = Measurement(value: 176, unit: .pounds)
        answers.goal = Goal(.lose, weeklyRate: Measurement(value: 1, unit: .pounds))
        answers.unitSystem = .imperial

        let targets = try logbook.completeSetup(answers)

        // 10 × 79.832 + 6.25 × 185.42 − 150 + 5 = 1812.2 kcal, × 1.55 = 2808.9 → 2809 kcal;
        // 1 lb a week is 0.4536 kg × 7,700 ÷ 7 = 499 kcal a day under it.
        #expect(try logbook.expenditure() == 2809)
        #expect(targets.macros.calories == 2310)
        #expect(try logbook.unitSystem() == .imperial)
        #expect(try logbook.weightHistory().weighIns.first?.weight.converted(to: .pounds).value.rounded() == 176)
    }

    @Test(arguments: [12, 121])
    func setupRejectsAgesTheFormulaIsNotFor(age: Int) throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")
        var answers = SetupAnswers.worked
        answers.age = age

        #expect(throws: LogbookError.invalidSetupAnswers) { try logbook.completeSetup(answers) }
        #expect(try logbook.targets(on: logbook.today) == nil)
        #expect(try logbook.expenditure() == nil)
    }

    @Test func setupRejectsAMissingHeightWeightOrWeeklyRate() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")
        var noHeight = SetupAnswers.worked
        noHeight.height = Measurement(value: 0, unit: .centimeters)
        var noWeight = SetupAnswers.worked
        noWeight.weight = Measurement(value: .nan, unit: .kilograms)
        var noRate = SetupAnswers.worked
        noRate.goal = Goal(.lose)

        for answers in [noHeight, noWeight, noRate] {
            #expect(throws: LogbookError.invalidSetupAnswers) { try logbook.completeSetup(answers) }
        }
        #expect(try logbook.isSetupPending())
    }
}

struct SetupWeighInTests {
    @Test func setupsWeightBecomesTheFirstWeighIn() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")

        try logbook.completeSetup(.worked)

        let history = try logbook.weightHistory()
        #expect(history.weighIns.map(\.weight) == [Measurement(value: 80, unit: .kilograms)])
        #expect(history.weighIns.first?.day == logbook.today)
    }

    @Test func runningSetupAgainSplitsMacrosFromTheTrendWeightWithoutAddingAWeighIn() throws {
        let clock = TestClock("2026-12-01T09:00:00-05:00")
        let logbook = try Logbook.fixture(clock: clock)
        try logbook.completeSetup(.worked)
        clock.set("2026-12-02T07:00:00-05:00")
        try logbook.logWeighIn(Measurement(value: 70, unit: .kilograms), at: clock.now)
        clock.set("2026-12-02T09:00:00-05:00")

        // Trend weight: 80 + 0.1 × (70 − 80) = 79 kg. The 90 kg typed here only feeds the formula.
        var answers = SetupAnswers.worked
        answers.weight = Measurement(value: 90, unit: .kilograms)
        let targets = try logbook.completeSetup(answers)

        // 10 × 90 + 1125 − 150 + 5 = 1880 × 1.55 = 2914 kcal, − 550 = 2364 kcal; protein 2.0 × 79 = 158 g.
        #expect(targets.macros.calories == 2364)
        #expect(targets.macros.protein == 158)
        #expect(try logbook.weightHistory().weighIns.count == 2)
        #expect(try logbook.setupDay() == Day(year: 2026, month: 12, day: 2))
    }
}

struct SetupPendingTests {
    @Test func setupIsOfferedOnFirstLaunch() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")

        #expect(try logbook.isSetupPending())
        #expect(try logbook.setupDay() == nil)
        #expect(try logbook.lastSetupAnswers() == nil)
    }

    @Test func completingSetupStopsOfferingItAndRemembersTheAnswers() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")

        try logbook.completeSetup(.worked)

        #expect(try !logbook.isSetupPending())
        #expect(try logbook.setupDay() == logbook.today)
        #expect(try logbook.lastSetupAnswers() == .worked)
    }

    @Test func skippingSetupStopsOfferingItWithoutSettingTargets() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")

        try logbook.skipSetup()

        #expect(try !logbook.isSetupPending())
        #expect(try logbook.targets(on: logbook.today) == nil)
        #expect(try logbook.setupDay() == nil)
    }

    @Test func targetsTypedInByHandCountAsSetUp() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")

        try logbook.setTargets(Targets(calories: 2200, protein: 160, carbs: 220, fat: 70), from: logbook.today)

        #expect(try !logbook.isSetupPending())
    }
}
