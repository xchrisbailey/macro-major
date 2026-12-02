import Foundation
import MacroMajorKit
import Testing

// Setup on Sunday 1 Nov 2026 with `SetupAnswers.worked`: Expenditure 2759 kcal, Targets
// 2209 kcal (losing 0.5 kg a week = 550 kcal a day), a first Weigh-in of 80 kg. The
// Check-in weekday defaults to setup's, so the first Check-in is Sunday 15 Nov.
private let setupDay = Day(year: 2026, month: 11, day: 1)
private let firstCheckIn = Day(year: 2026, month: 11, day: 15)

private func november(_ dayOfNovember: Int) -> Day {
    Day(year: 2026, month: 11, day: dayOfNovember)
}

/// A Logbook set up on 1 Nov, with the clock movable for the Check-in.
private func setUpLogbook(_ answers: SetupAnswers = .worked) throws -> (Logbook, TestClock) {
    let clock = TestClock("2026-11-01T08:00:00-05:00")
    let logbook = try Logbook.fixture(clock: clock)
    try logbook.completeSetup(answers)
    return (logbook, clock)
}

extension Logbook {
    /// Logs `calories` and a morning Weigh-in of `kilograms` on every Day in `days`.
    func logSteadyDays(_ days: ClosedRange<Int>, calories: Double, kilograms: Double?) throws {
        for dayOfNovember in days {
            let day = november(dayOfNovember)
            try quickAdd(Macros(calories: calories, protein: 0, carbs: 0, fat: 0), to: .lunch, on: day)
            if let kilograms {
                try logWeighIn(kilograms, on: day)
            }
        }
    }

    func logWeighIn(_ kilograms: Double, on day: Day) throws {
        let morning = calendar.date(byAdding: .hour, value: 7, to: day.startDate(in: calendar))!
        try logWeighIn(Measurement(value: kilograms, unit: .kilograms), at: morning)
    }
}

extension CheckInStatus {
    var dueCheckIn: CheckIn? {
        if case .due(let checkIn) = self { checkIn } else { nil }
    }

    var proposal: CheckIn.Proposal? {
        if case .proposal(let proposal) = dueCheckIn?.outcome { proposal } else { nil }
    }
}

struct CheckInTests {
    @Test func thereAreNoCheckInsBeforeSetupOrAnyLogEntry() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T09:00:00-05:00")
        try logbook.skipSetup()

        #expect(try logbook.checkInStatus() == .notStarted)
        #expect(try logbook.checkInWeekday() == nil)
    }

    @Test func withoutSetupTheFirstCheckInComesTwoWeeksAfterTheFirstLogEntryAndTakesItsEstimateAsItIs() throws {
        let clock = TestClock("2026-11-01T08:00:00-05:00")
        let logbook = try Logbook.fixture(clock: clock)
        try logbook.skipSetup()
        try logbook.setTargets(Targets(calories: 2100, protein: 150, carbs: 220, fat: 70), from: setupDay)
        #expect(throws: LogbookError.expenditureUnknown) { try logbook.setGoal(.maintain) }

        try logbook.logSteadyDays(1...14, calories: 2259, kilograms: 80)
        clock.set("2026-11-14T20:00:00-05:00")
        #expect(try logbook.checkInStatus() == .waiting(until: firstCheckIn))
        #expect(try logbook.checkInWeekday() == 1)

        clock.set("2026-11-15T09:00:00-05:00")
        let checkIn = try #require(try logbook.checkInStatus().dueCheckIn)
        guard case .proposal(let proposal) = checkIn.outcome else {
            Issue.record("Expected a proposal")
            return
        }
        // 14 Logged days at 2259 kcal with a steady Trend weight. There's no earlier
        // Expenditure to blend with, so the estimate is taken as it is.
        #expect(proposal.window == november(1)...november(14))
        #expect(proposal.previousExpenditure == nil)
        #expect(proposal.expenditure == 2259)
        // No Goal yet means maintaining; 2259 kcal is within 200 of today's 2100.
        #expect(proposal.targets.macros.calories == 2259)

        try logbook.accept(checkIn)

        // What the Check-in learned now lets the Goal set Targets.
        #expect(try logbook.expenditure() == 2259)
        let targets = try logbook.setGoal(Goal(.lose, weeklyRate: Measurement(value: 0.5, unit: .kilograms)))
        #expect(targets.macros.calories == 1709)
    }

    @Test func theFirstCheckInWaitsFourteenDaysFromSetup() throws {
        let (logbook, clock) = try setUpLogbook()
        try logbook.logSteadyDays(1...14, calories: 2259, kilograms: 80)

        clock.set("2026-11-14T20:00:00-05:00")
        #expect(try logbook.checkInStatus() == .waiting(until: firstCheckIn))

        clock.set("2026-11-15T07:00:00-05:00")
        #expect(try logbook.checkInStatus().dueCheckIn?.day == firstCheckIn)
    }

    /// Steady 80 kg, so the Trend weight doesn't move and Expenditure is just intake.
    @Test func expenditureIsReEstimatedFromIntakeAndBlendedHalfwayWithThePreviousEstimate() throws {
        let (logbook, clock) = try setUpLogbook()
        try logbook.logSteadyDays(1...14, calories: 2259, kilograms: 80)
        clock.set("2026-11-15T09:00:00-05:00")

        let proposal = try #require(try logbook.checkInStatus().proposal)

        // 14 Logged days (1–14 Nov, the 21-day window starts at setup) averaging 2259 kcal,
        // Trend weight unchanged: this window alone says 2259 kcal a day.
        #expect(proposal.window == setupDay...november(14))
        #expect(proposal.windowDays == 14)
        #expect(proposal.loggedDays == 14)
        #expect(proposal.averageIntake == 2259)
        #expect(proposal.trendChange.value == 0)
        #expect(proposal.estimatedExpenditure == 2259)
        // Halfway from 2759 to 2259.
        #expect(proposal.previousExpenditure == 2759)
        #expect(proposal.expenditure == 2509)
    }

    @Test func theCalorieTargetMovesAtMost200KcalPerCheckIn() throws {
        let (logbook, clock) = try setUpLogbook()
        try logbook.logSteadyDays(1...14, calories: 2259, kilograms: 80)
        clock.set("2026-11-15T09:00:00-05:00")

        let proposal = try #require(try logbook.checkInStatus().proposal)

        // 2509 − 550 = 1959 kcal is 250 under today's 2209, so it stops at 2009.
        // Protein 2.0 × 80 = 160 g; fat 25% of 2009 ÷ 9 = 55.8 → 56 g;
        // carbs (2009 − 640 − 504) ÷ 4 = 216.25 → 216 g.
        #expect(proposal.currentTargets?.macros.calories == 2209)
        #expect(proposal.isCapped)
        #expect(proposal.targets == Targets(calories: 2009, protein: 160, carbs: 216, fat: 56))
    }

    @Test func aSmallerChangeIsNotCapped() throws {
        let (logbook, clock) = try setUpLogbook()
        try logbook.logSteadyDays(1...14, calories: 2659, kilograms: 80)
        clock.set("2026-11-15T09:00:00-05:00")

        let proposal = try #require(try logbook.checkInStatus().proposal)

        // Halfway from 2759 to 2659 is 2709; 2709 − 550 = 2159 kcal, 50 under 2209.
        // Fat 25% of 2159 ÷ 9 = 59.97 → 60 g; carbs (2159 − 640 − 540) ÷ 4 = 244.75 → 245 g.
        #expect(proposal.expenditure == 2709)
        #expect(!proposal.isCapped)
        #expect(proposal.targets == Targets(calories: 2159, protein: 160, carbs: 245, fat: 60))
    }

    @Test func aFallingTrendWeightAddsTheEnergyOfTheWeightLost() throws {
        let (logbook, clock) = try setUpLogbook()
        try logbook.logSteadyDays(1...14, calories: 2400, kilograms: nil)
        for weighInDay in [8, 10, 12] {
            try logbook.logWeighIn(79, on: november(weighInDay))
        }
        clock.set("2026-11-15T09:00:00-05:00")

        let proposal = try #require(try logbook.checkInStatus().proposal)

        // Trend weight: 80 from setup, then 79.9 (8 Nov), 79.81 (10 Nov), 79.729 (12 Nov),
        // carried to 14 Nov. Over the 13 days from 1 to 14 Nov it fell 0.271 kg:
        // 0.271 × 7,700 ÷ 13 = 160.5 kcal a day burnt beyond the 2400 eaten.
        #expect(proposal.trendChangeDays == 13)
        #expect(abs(proposal.trendChange.value - -0.271) < 0.000_001)
        #expect(abs(proposal.estimatedExpenditure - 2560.515) < 0.001)
        // Halfway from 2759 to 2560.5 = 2659.76 → 2660; 2660 − 550 = 2110 kcal.
        // Protein 2.0 × 79.729 = 159 g; fat 25% of 2110 ÷ 9 = 58.6 → 59 g;
        // carbs (2110 − 636 − 531) ÷ 4 = 235.75 → 236 g.
        #expect(proposal.expenditure == 2660)
        #expect(proposal.targets == Targets(calories: 2110, protein: 159, carbs: 236, fat: 59))
    }

    @Test func onlyLoggedDaysCountTowardExpenditure() throws {
        let (logbook, clock) = try setUpLogbook()
        for dayOfNovember in 1...14 {
            try logbook.logWeighIn(80, on: november(dayOfNovember))
            switch dayOfNovember {
            case 10:
                // A Day the user stopped logging at lunch.
                try logbook.quickAdd(Macros(calories: 500, protein: 0, carbs: 0, fat: 0), to: .breakfast, on: november(10))
                try logbook.markDay(november(10), as: .incomplete)
            case 12:
                try logbook.markDay(november(12), as: .complete)
            case 13:
                // Nothing logged and not marked: unknown, not zero.
                break
            default:
                try logbook.quickAdd(Macros(calories: 2259, protein: 0, carbs: 0, fat: 0), to: .lunch, on: november(dayOfNovember))
            }
        }
        clock.set("2026-11-15T09:00:00-05:00")

        let checkIn = try #require(try logbook.checkInStatus().dueCheckIn)
        let proposal = try #require(try logbook.checkInStatus().proposal)

        // 8, 9, 11, 12 (fasting) and 14 Nov: exactly the 5 Logged days needed this week.
        #expect(checkIn.recentLoggedDays == 5)
        // 11 Days at 2259 plus the fasting day at 0, over 12 Logged days = 2070.8 kcal.
        #expect(proposal.loggedDays == 12)
        #expect(abs(proposal.averageIntake - 24849.0 / 12) < 0.000_001)
        // Halfway from 2759 to 2070.8 = 2414.9 → 2415.
        #expect(proposal.expenditure == 2415)
    }

    @Test func theNextCheckInBlendsWithTheExpenditureTheLastOneSet() throws {
        let (logbook, clock) = try setUpLogbook()
        try logbook.logSteadyDays(1...14, calories: 2259, kilograms: 80)
        clock.set("2026-11-15T09:00:00-05:00")
        let first = try #require(try logbook.checkInStatus().dueCheckIn)
        try logbook.accept(first)
        try logbook.logSteadyDays(15...21, calories: 2259, kilograms: 80)

        clock.set("2026-11-22T09:00:00-05:00")
        let proposal = try #require(try logbook.checkInStatus().proposal)

        // The full 21-day window, 1–21 Nov, still says 2259; halfway from 2509 is 2384.
        // 2384 − 550 = 1834 kcal, 175 under 2009. Fat 25% of 1834 ÷ 9 = 50.9 → 51 g;
        // carbs (1834 − 640 − 459) ÷ 4 = 183.75 → 184 g.
        #expect(proposal.window == november(1)...november(21))
        #expect(proposal.windowDays == 21)
        #expect(proposal.previousExpenditure == 2509)
        #expect(proposal.expenditure == 2384)
        #expect(proposal.currentTargets?.macros.calories == 2009)
        #expect(proposal.targets == Targets(calories: 1834, protein: 160, carbs: 184, fat: 51))
    }

    @Test func theCalorieFloorAppliesAfterTheCap() throws {
        // Resting energy 1345.25 kcal, so the floor is 1346 kcal; Expenditure 1614 kcal.
        var answers = SetupAnswers.worked
        answers.sex = .female
        answers.age = 45
        answers.height = Measurement(value: 165, unit: .centimeters)
        answers.weight = Measurement(value: 70, unit: .kilograms)
        answers.activityLevel = .sedentary
        answers.goal = .maintain
        let (logbook, clock) = try setUpLogbook(answers)
        // Typed Targets aren't floored.
        try logbook.setTargets(Targets(calories: 1000, protein: 140, carbs: 50, fat: 30), from: setupDay)
        try logbook.logSteadyDays(1...14, calories: 1614, kilograms: 70)
        clock.set("2026-11-15T09:00:00-05:00")

        let proposal = try #require(try logbook.checkInStatus().proposal)

        // Maintaining at 1614 kcal is 614 above 1000, capped to 1200, then raised to the floor.
        // Protein 140 g; fat max(37.4, 42 floor) = 42 g; carbs (1346 − 560 − 378) ÷ 4 = 102 g.
        #expect(proposal.expenditure == 1614)
        #expect(proposal.isCapped)
        #expect(proposal.calorieTarget.proposed == 1200)
        #expect(proposal.calorieTarget.isRaisedToFloor)
        #expect(proposal.targets == Targets(calories: 1346, protein: 140, carbs: 102, fat: 42))
    }

    @Test func tooFewLoggedDaysOrWeighInsHoldTargetsAndSayWhy() throws {
        let (logbook, clock) = try setUpLogbook()
        try logbook.logSteadyDays(1...11, calories: 2259, kilograms: nil)
        // Three Weigh-ins on one morning are one Day with a Weigh-in.
        for _ in 1...3 {
            try logbook.logWeighIn(80, on: november(9))
        }
        try logbook.logWeighIn(80, on: november(12))
        clock.set("2026-11-15T09:00:00-05:00")

        let checkIn = try #require(try logbook.checkInStatus().dueCheckIn)

        // 8–11 Nov logged (4 Days); Weigh-ins on 9 and 12 Nov (2 Days).
        #expect(checkIn.outcome == .held([.tooFewLoggedDays(4), .tooFewWeighIns(2)]))

        try logbook.decline(checkIn)

        #expect(try logbook.targets(on: logbook.today)?.macros.calories == 2209)
        #expect(try logbook.expenditure() == 2759)
        guard case .upToDate(let last, let next) = try logbook.checkInStatus() else {
            Issue.record("Expected the held Check-in to be recorded")
            return
        }
        #expect(last.decision == .held)
        #expect(last.proposedTargets == nil)
        #expect(next == november(22))
        #expect(throws: LogbookError.checkInHasNoProposal) { try logbook.accept(checkIn) }
    }

    @Test func aMissedCheckInIsOfferedOnTheNextLaunch() throws {
        let (logbook, clock) = try setUpLogbook()
        try logbook.logSteadyDays(1...14, calories: 2259, kilograms: 80)

        // The app isn't opened on Sunday; it's next opened on Wednesday.
        clock.set("2026-11-18T12:00:00-05:00")
        let checkIn = try #require(try logbook.checkInStatus().dueCheckIn)
        #expect(checkIn.day == firstCheckIn)

        try logbook.accept(checkIn)

        // New Targets apply from the Day it was accepted; the Days before keep theirs.
        #expect(try logbook.targets(on: november(18))?.macros.calories == 2009)
        #expect(try logbook.targets(on: november(17))?.macros.calories == 2209)
        #expect(try logbook.checkInStatus() == .upToDate(
            last: CheckInRecord(
                day: firstCheckIn,
                decision: .accepted,
                answeredOn: november(18),
                expenditure: 2509,
                proposedTargets: Targets(calories: 2009, protein: 160, carbs: 216, fat: 56)
            ),
            next: november(22)
        ))
    }

    @Test func severalMissedWeeksOfferOnlyTheLatestCheckIn() throws {
        let (logbook, clock) = try setUpLogbook()
        try logbook.logSteadyDays(1...28, calories: 2259, kilograms: 80)

        clock.set("2026-12-01T09:00:00-05:00")

        #expect(try logbook.checkInStatus().dueCheckIn?.day == november(29))
    }

    @Test func decliningKeepsTargetsButRecordsTheAnswerAndTheNewExpenditure() throws {
        let (logbook, clock) = try setUpLogbook()
        try logbook.logSteadyDays(1...14, calories: 2259, kilograms: 80)
        clock.set("2026-11-15T09:00:00-05:00")
        let checkIn = try #require(try logbook.checkInStatus().dueCheckIn)

        try logbook.decline(checkIn)

        #expect(try logbook.targets(on: logbook.today)?.macros.calories == 2209)
        #expect(try logbook.expenditure() == 2509)
        guard case .upToDate(let last, _) = try logbook.checkInStatus() else {
            Issue.record("Expected the declined Check-in to be recorded")
            return
        }
        #expect(last.decision == .declined)
        #expect(last.proposedTargets?.macros.calories == 2009)
        #expect(throws: LogbookError.checkInAlreadyAnswered) { try logbook.accept(checkIn) }
    }

    @Test func theUserChoosesTheCheckInWeekday() throws {
        let (logbook, clock) = try setUpLogbook()
        #expect(try logbook.checkInWeekday() == 1)

        try logbook.setCheckInWeekday(4)

        // The first Wednesday at least 14 days after setup.
        clock.set("2026-11-15T09:00:00-05:00")
        #expect(try logbook.checkInWeekday() == 4)
        #expect(try logbook.checkInStatus() == .waiting(until: november(18)))
        #expect(throws: LogbookError.invalidCheckInWeekday) { try logbook.setCheckInWeekday(8) }
    }

    @Test func movingTheWeekdayKeepsAWeekBetweenCheckIns() throws {
        let (logbook, clock) = try setUpLogbook()
        try logbook.logSteadyDays(1...14, calories: 2259, kilograms: 80)
        clock.set("2026-11-15T09:00:00-05:00")
        try logbook.accept(try #require(try logbook.checkInStatus().dueCheckIn))

        // Moved to Tuesday on Wednesday 18 Nov: Tuesday 17 Nov is too soon after 15 Nov.
        clock.set("2026-11-18T09:00:00-05:00")
        try logbook.setCheckInWeekday(3)

        guard case .upToDate(_, let next) = try logbook.checkInStatus() else {
            Issue.record("Expected no Check-in due")
            return
        }
        #expect(next == november(24))
    }

    @Test func runningSetupAgainKeepsWhatCheckInsLearnedAndTheirSchedule() throws {
        let (logbook, clock) = try setUpLogbook()
        try logbook.logSteadyDays(1...14, calories: 2259, kilograms: 80)
        clock.set("2026-11-15T09:00:00-05:00")
        #expect(try logbook.learnedExpenditure() == nil)
        try logbook.accept(try #require(try logbook.checkInStatus().dueCheckIn))
        #expect(try logbook.learnedExpenditure() == 2509)

        clock.set("2026-11-18T09:00:00-05:00")
        var answers = SetupAnswers.worked
        answers.activityLevel = .sedentary
        answers.goal = .maintain
        let targets = try logbook.completeSetup(answers)

        // The formula would start from 2136 kcal; the Check-in's 2509 stays, and maintaining
        // sets calories to it.
        #expect(try logbook.expenditure() == 2509)
        #expect(targets.macros.calories == 2509)
        #expect(try logbook.lastSetupAnswers() == answers)
        // The next Check-in is still a week after the last, not 14 days after this run.
        guard case .upToDate(_, let next) = try logbook.checkInStatus() else {
            Issue.record("Expected no Check-in due")
            return
        }
        #expect(next == november(22))
    }

    @Test func setupRunAfterACheckInWithoutSetupKeepsItsExpenditureButSetsTheFloor() throws {
        let clock = TestClock("2026-11-01T08:00:00-05:00")
        let logbook = try Logbook.fixture(clock: clock)
        try logbook.skipSetup()
        try logbook.setTargets(Targets(calories: 2100, protein: 150, carbs: 220, fat: 70), from: setupDay)
        try logbook.logSteadyDays(1...14, calories: 2259, kilograms: 80)
        clock.set("2026-11-15T09:00:00-05:00")
        try logbook.accept(try #require(try logbook.checkInStatus().dueCheckIn))

        clock.set("2026-11-18T09:00:00-05:00")
        let targets = try logbook.completeSetup(.worked)

        // 2259 − 550 = 1709 kcal is under the profile's resting energy (1780 kcal at 80 kg),
        // which is now known, so the floor holds it up.
        #expect(try logbook.expenditure() == 2259)
        #expect(targets.macros.calories == 1780)
        guard case .upToDate(_, let next) = try logbook.checkInStatus() else {
            Issue.record("Expected no Check-in due")
            return
        }
        #expect(next == november(22))
    }

    @Test func statusUpdatesFollowTheAnswer() async throws {
        let (logbook, clock) = try setUpLogbook()
        try logbook.logSteadyDays(1...14, calories: 2259, kilograms: 80)
        clock.set("2026-11-15T09:00:00-05:00")
        var updates = logbook.checkInStatusUpdates().makeAsyncIterator()

        let checkIn = try #require(try await updates.next()?.dueCheckIn)
        try logbook.accept(checkIn)

        guard case .upToDate(let last, _) = try await updates.next() else {
            Issue.record("Expected the status to follow the answer")
            return
        }
        #expect(last.decision == .accepted)
    }
}
