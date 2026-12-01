import Foundation
import MacroMajorKit
import Testing

struct MacroSplitTests {
    @Test func theDefaultSplitIsTwoGramsProteinAQuarterFatAndCarbsTheRest() {
        let targets = MacroSplit.default.targets(calories: 2500, bodyWeight: Measurement(value: 75, unit: .kilograms))

        // Protein 150 g (600 kcal); fat 25% of 2500 ÷ 9 = 69.4 → 69 g (621 kcal); carbs 1279 ÷ 4 = 319.75 → 320 g.
        #expect(targets == Targets(calories: 2500, protein: 150, carbs: 320, fat: 69))
    }

    @Test func fatNeverDropsBelowItsFloorPerKilogram() {
        let targets = MacroSplit.default.targets(calories: 2000, bodyWeight: Measurement(value: 110, unit: .kilograms))

        // 25% of 2000 ÷ 9 = 55.6 g is under the 0.6 × 110 = 66 g floor.
        // Carbs: (2000 − 880 − 594) ÷ 4 = 131.5 → 132 g.
        #expect(targets == Targets(calories: 2000, protein: 220, carbs: 132, fat: 66))
    }

    @Test func bodyWeightInPoundsIsConvertedBeforeSplitting() {
        let targets = MacroSplit.default.targets(calories: 2000, bodyWeight: Measurement(value: 200, unit: .pounds))

        // 200 lb = 90.72 kg → protein 181 g.
        #expect(targets.macros.protein == 181)
    }

    @Test func carbsBottomOutAtZeroWhenProteinAndFatUseEveryCalorie() {
        let targets = MacroSplit.default.targets(calories: 1000, bodyWeight: Measurement(value: 120, unit: .kilograms))

        #expect(targets.macros.carbs == 0)
    }
}

struct EditingMacroSplitTests {
    @Test func editingTheSplitReSplitsTodaysCaloriesFromTheTrendWeight() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")
        try logbook.completeSetup(.worked)

        let split = MacroSplit(proteinPerKilogram: 1.6, fatShare: 0.3, fatFloorPerKilogram: 0.6)
        let targets = try logbook.setMacroSplit(split)

        // 2209 kcal at 80 kg: protein 128 g; fat 30% ÷ 9 = 73.6 → 74 g; carbs (2209 − 512 − 666) ÷ 4 = 257.75 → 258 g.
        let expected = Targets(calories: 2209, protein: 128, carbs: 258, fat: 74)
        #expect(targets == expected)
        #expect(try logbook.targets(on: logbook.today) == expected)
        #expect(try logbook.macroSplit() == split)
    }

    @Test func theEditedSplitIsUsedWhenTheGoalChanges() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")
        try logbook.completeSetup(.worked)
        try logbook.setMacroSplit(MacroSplit(proteinPerKilogram: 1.6, fatShare: 0.3, fatFloorPerKilogram: 0.6))

        let targets = try logbook.setGoal(.maintain)

        // 2759 kcal: protein 128 g; fat 30% ÷ 9 = 92 g; carbs (2759 − 512 − 828) ÷ 4 = 354.75 → 355 g.
        #expect(targets == Targets(calories: 2759, protein: 128, carbs: 355, fat: 92))
    }

    @Test func theSplitIsTheDefaultUntilEdited() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")

        #expect(try logbook.macroSplit() == MacroSplit(proteinPerKilogram: 2.0, fatShare: 0.25, fatFloorPerKilogram: 0.6))
    }

    @Test func savingASplitWithoutTargetsLeavesThemUnset() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")

        #expect(try logbook.setMacroSplit(MacroSplit(proteinPerKilogram: 1.8, fatShare: 0.3, fatFloorPerKilogram: 0.5)) == nil)
        #expect(try logbook.targets(on: logbook.today) == nil)
    }

    @Test(arguments: [
        MacroSplit(proteinPerKilogram: -1, fatShare: 0.25, fatFloorPerKilogram: 0.6),
        MacroSplit(proteinPerKilogram: 2, fatShare: 1, fatFloorPerKilogram: 0.6),
        MacroSplit(proteinPerKilogram: 2, fatShare: 0.25, fatFloorPerKilogram: .infinity),
    ])
    func impossibleSplitsAreRejected(split: MacroSplit) throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")
        try logbook.completeSetup(.worked)

        #expect(throws: LogbookError.invalidMacroSplit) { try logbook.setMacroSplit(split) }
        #expect(try logbook.macroSplit() == .default)
    }
}
