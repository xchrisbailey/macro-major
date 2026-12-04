import Foundation
import GRDB

extension Logbook {
    /// Saves the setup calculator's answers and sets Targets from today: starting
    /// Expenditure plus the Goal's daily change, split into grams by the Macro split.
    ///
    /// The weight becomes the first Weigh-in when there are none yet, so the Trend weight
    /// starts from it; after that, protein and the fat floor follow the Trend weight.
    ///
    /// Once a Check-in has worked out an Expenditure from the user's own data, running setup
    /// again only updates the profile (for resting energy and the calorie floor) and the
    /// Goal: the learned Expenditure stays, and Check-ins carry on from where they started
    /// rather than waiting 14 days again.
    @discardableResult
    public func completeSetup(_ answers: SetupAnswers) throws -> Targets {
        guard answers.isValid else { throw LogbookError.invalidSetupAnswers }
        let today = today
        let now = now()
        let calendar = calendar
        return try database.writer.write { db in
            let hasLearnedExpenditure = try Self.hasLearnedExpenditure(in: db)
            var setup = StoredSetup(day: today, answers: answers)
            if hasLearnedExpenditure {
                setup.checkInStartDay = try Self.checkInStartDay(in: db)?.description
            }
            try SettingRow(key: SettingRow.unitSystemKey, value: answers.unitSystem.rawValue).upsert(db)
            try SettingRow.save(setup, forKey: SettingRow.setupKey, in: db)
            try SettingRow.save(StoredGoal(answers.goal), forKey: SettingRow.goalKey, in: db)
            if !hasLearnedExpenditure {
                try SettingRow.save(answers.startingExpenditure.rounded(), forKey: SettingRow.expenditureKey, in: db)
            }
            if try WeighInRow.fetchCount(db) == 0 {
                let weighIn = WeighIn(id: UUID(), day: today, weighedAt: now, weight: answers.weight.converted(to: .kilograms))
                try WeighInRow(weighIn).insert(db)
            }
            return try Self.targetsFollowingGoal(from: today, in: db, calendar: calendar)
        }
    }

    /// Marks setup as skipped so it isn't offered again on launch; the user types Targets
    /// instead.
    public func skipSetup() throws {
        let today = today
        try database.writer.write { db in
            try SettingRow.save(today.description, forKey: SettingRow.setupSkippedKey, in: db)
        }
    }

    /// Whether to offer setup on launch: true until the user completes or skips it, or sets
    /// Targets some other way.
    public func isSetupPending() throws -> Bool {
        try database.writer.read { db in
            try SettingRow.fetchOne(db, key: SettingRow.setupKey) == nil
                && SettingRow.fetchOne(db, key: SettingRow.setupSkippedKey) == nil
                && TargetsRow.fetchCount(db) == 0
        }
    }

    /// The Day setup was last completed, or `nil` if it never was.
    public func setupDay() throws -> Day? {
        try database.writer.read { db in
            try SettingRow.load(StoredSetup.self, forKey: SettingRow.setupKey, in: db).flatMap { Day(iso8601: $0.day) }
        }
    }

    /// The last setup's answers with the current Goal and units, to start the calculator
    /// from when it's run again; `nil` if it never ran.
    public func lastSetupAnswers() throws -> SetupAnswers? {
        try database.writer.read { db in
            guard let setup = try SettingRow.load(StoredSetup.self, forKey: SettingRow.setupKey, in: db) else { return nil }
            return SetupAnswers(
                sex: setup.sex,
                age: setup.age,
                height: Measurement(value: setup.heightCentimeters, unit: .centimeters),
                weight: setup.weight,
                activityLevel: setup.activityLevel,
                goal: try Self.goal(in: db) ?? .maintain,
                unitSystem: try Self.unitSystem(in: db) ?? .metric
            )
        }
    }

    /// The current Expenditure in kcal a day, or `nil` before setup.
    public func expenditure() throws -> Double? {
        try database.writer.read { db in try SettingRow.load(Double.self, forKey: SettingRow.expenditureKey, in: db) }
    }

    /// The Expenditure Check-ins have worked out from the user's own data, which running
    /// setup again keeps; `nil` until a Check-in has estimated one.
    public func learnedExpenditure() throws -> Double? {
        try database.writer.read { db in
            try Self.hasLearnedExpenditure(in: db)
                ? SettingRow.load(Double.self, forKey: SettingRow.expenditureKey, in: db)
                : nil
        }
    }

    static func hasLearnedExpenditure(in db: Database) throws -> Bool {
        try CheckInRow.filter(Column("expenditure") != nil).fetchCount(db) > 0
    }

    /// The current Goal, or `nil` before setup.
    public func goal() throws -> Goal? {
        try database.writer.read { db in try Self.goal(in: db) }
    }

    /// Changes the Goal and sets Targets from today straight away, from the current
    /// Expenditure, the Macro split and the Trend weight.
    @discardableResult
    public func setGoal(_ goal: Goal) throws -> Targets {
        guard goal.isValid else { throw LogbookError.invalidGoal }
        let today = today
        let calendar = calendar
        return try database.writer.write { db in
            try SettingRow.save(StoredGoal(goal), forKey: SettingRow.goalKey, in: db)
            return try Self.targetsFollowingGoal(from: today, in: db, calendar: calendar)
        }
    }

    /// The calorie target `goal` gives from the current Expenditure and Trend weight,
    /// without saving anything, so the app can say when the floor holds it up. `nil` before
    /// setup.
    public func calorieTarget(for goal: Goal) throws -> CalorieTarget? {
        let today = today
        let calendar = calendar
        return try database.writer.read { db in
            guard let expenditure = try SettingRow.load(Double.self, forKey: SettingRow.expenditureKey, in: db) else {
                return nil
            }
            return try CalorieTarget(
                proposed: expenditure + goal.dailyEnergyChange,
                restingEnergy: Self.restingEnergy(on: today, in: db, calendar: calendar)
            )
        }
    }

    /// The Macro split in use: the user's, or the default until they edit it.
    public func macroSplit() throws -> MacroSplit {
        try database.writer.read { db in try Self.macroSplit(in: db) }
    }

    /// Saves the Macro split and, when there are Targets today, re-splits their calories
    /// into grams from today. Returns the new Targets, or `nil` when there were none.
    @discardableResult
    public func setMacroSplit(_ macroSplit: MacroSplit) throws -> Targets? {
        guard macroSplit.isValid else { throw LogbookError.invalidMacroSplit }
        let today = today
        let calendar = calendar
        return try database.writer.write { db in
            try SettingRow.save(macroSplit, forKey: SettingRow.macroSplitKey, in: db)
            guard let current = try Self.targets(on: today, in: db) else { return nil }
            let bodyWeight = try Self.bodyWeight(on: today, in: db, calendar: calendar)
            let targets = macroSplit.targets(calories: current.macros.calories, bodyWeight: bodyWeight)
            try Self.setTargets(targets, from: today, in: db)
            return targets
        }
    }

    static func goal(in db: Database) throws -> Goal? {
        try SettingRow.load(StoredGoal.self, forKey: SettingRow.goalKey, in: db)?.goal
    }

    static func macroSplit(in db: Database) throws -> MacroSplit {
        try SettingRow.load(MacroSplit.self, forKey: SettingRow.macroSplitKey, in: db) ?? .default
    }

    /// The weight protein and the fat floor are based on: the Trend weight, or the weight
    /// given at setup if every Weigh-in has since been deleted.
    static func bodyWeight(on day: Day, in db: Database, calendar: Calendar) throws -> Measurement<UnitMass> {
        if let trendWeight = try weightHistory(through: day, in: db, calendar: calendar).trendWeight(on: day) {
            return trendWeight
        }
        guard let setup = try SettingRow.load(StoredSetup.self, forKey: SettingRow.setupKey, in: db) else {
            throw LogbookError.bodyWeightUnknown
        }
        return setup.weight
    }

    /// Resting energy from the setup profile at today's body weight, for the calorie floor;
    /// `nil` when setup never ran.
    static func restingEnergy(on day: Day, in db: Database, calendar: Calendar) throws -> Double? {
        guard let setup = try SettingRow.load(StoredSetup.self, forKey: SettingRow.setupKey, in: db) else { return nil }
        return try setup.restingEnergy(at: bodyWeight(on: day, in: db, calendar: calendar))
    }

    /// Sets Targets from `day` to the current Expenditure plus the Goal's daily change,
    /// held at the calorie floor and split by the current Macro split.
    static func targetsFollowingGoal(from day: Day, in db: Database, calendar: Calendar) throws -> Targets {
        guard let expenditure = try SettingRow.load(Double.self, forKey: SettingRow.expenditureKey, in: db) else {
            throw LogbookError.expenditureUnknown
        }
        let goal = try goal(in: db) ?? .maintain
        let calorieTarget = try CalorieTarget(
            proposed: expenditure + goal.dailyEnergyChange,
            restingEnergy: restingEnergy(on: day, in: db, calendar: calendar)
        )
        let targets = try macroSplit(in: db).targets(
            calories: calorieTarget.calories,
            bodyWeight: bodyWeight(on: day, in: db, calendar: calendar)
        )
        try setTargets(targets, from: day, in: db)
        return targets
    }
}

extension SetupAnswers {
    /// Whether setup can use these answers: an age from 13 to 120 (the formula is for
    /// adults and teenagers), a height and weight above zero, and a valid Goal.
    public var isValid: Bool {
        let centimeters = height.converted(to: .centimeters).value
        let kilograms = weight.converted(to: .kilograms).value
        return (13...120).contains(age)
            && centimeters.isFinite && centimeters > 0
            && kilograms.isFinite && kilograms > 0
            && goal.isValid
    }
}
