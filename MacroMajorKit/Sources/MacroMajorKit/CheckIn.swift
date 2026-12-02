import Foundation

/// The weekly moment on the user's chosen weekday when the app re-estimates Expenditure
/// and proposes Targets for the user to accept or decline.
///
/// The Check-in looks back from the Day before ``day``: intake on Logged days over the
/// last 21 days (from the start Day, if that's more recent) and the change in Trend weight
/// over the same Days. It only proposes Targets with enough recent data; otherwise it holds
/// them and says why.
///
/// Check-ins start from setup's Day, or for a user who skipped setup, from the Day of their
/// first Log entry. Without setup there's no starting Expenditure, so the first Check-in
/// takes its estimate as it is.
public struct CheckIn: Hashable, Identifiable, Sendable {
    /// Days the first Check-in waits after the start Day, so early noise doesn't drive Targets.
    public static let firstCheckInWait = 14
    /// Days of intake and Trend weight change a Check-in estimates Expenditure from.
    public static let windowLength = 21
    /// Logged days needed in the 7 Days before a Check-in.
    public static let minimumLoggedDays = 5
    /// Days with a Weigh-in needed in the 7 Days before a Check-in.
    public static let minimumWeighInDays = 3
    /// The most a Check-in moves the calorie target, in kcal. The calorie floor can still
    /// raise it further.
    public static let maximumCalorieChange = 200.0
    /// How far each Check-in moves Expenditure from the previous estimate toward what its
    /// window alone says.
    ///
    /// Half. The 21-day window already shares two weeks with the previous Check-in's, so
    /// the window's estimate is smooth to begin with; halving again means one badly
    /// logged week (say 500 kcal a day short for 7 days, ~167 kcal off the 21-day mean)
    /// moves Expenditure ~83 kcal, while a setup estimate that's 500 kcal wrong is within
    /// ~60 kcal after three Check-ins (500 → 250 → 125 → 63). A quarter would take six
    /// weeks to get there; a whole would let every logging slip straight into Targets.
    public static let blendWeight = 0.5

    /// The Day the Check-in is for: a chosen weekday at least 14 days after the start Day.
    /// The Check-in looks at the Days before it.
    public let day: Day
    /// Logged days in the 7 Days before ``day``.
    public let recentLoggedDays: Int
    /// Days with at least one Weigh-in in the 7 Days before ``day``.
    public let recentWeighInDays: Int
    public let outcome: Outcome

    /// There's at most one Check-in per Day.
    public var id: Day { day }

    public enum Outcome: Hashable, Sendable {
        case proposal(Proposal)
        /// Too little data to move Targets; they stay as they are.
        case held([HoldReason])
    }

    public enum HoldReason: Hashable, Sendable, Identifiable {
        /// Fewer than 5 Logged days in the past 7 Days; carries how many there were.
        case tooFewLoggedDays(Int)
        /// Weigh-ins on fewer than 3 of the past 7 Days; carries how many Days had one.
        case tooFewWeighIns(Int)

        /// A held Check-in gives each reason at most once, so its kind identifies it.
        public var id: String {
            switch self {
            case .tooFewLoggedDays: "tooFewLoggedDays"
            case .tooFewWeighIns: "tooFewWeighIns"
            }
        }
    }

    /// What the Check-in found and the Targets it proposes, with the numbers behind them.
    public struct Proposal: Hashable, Sendable {
        /// First and last Day the Expenditure estimate looked at.
        public let window: ClosedRange<Day>
        /// Days in the window: 21, or fewer while the start Day is more recent.
        public let windowDays: Int
        /// Logged days in the window.
        public let loggedDays: Int
        /// Mean calories a Logged day in the window, counting fasting days as zero.
        public let averageIntake: Double
        /// Trend weight at the end of the window less Trend weight just before it.
        public let trendChange: Measurement<UnitMass>
        /// Days the Trend weight change is spread over.
        public let trendChangeDays: Int
        /// What this window alone says Expenditure is, in kcal a day.
        public let estimatedExpenditure: Double
        /// Expenditure before this Check-in; `nil` for a first Check-in without setup.
        public let previousExpenditure: Double?
        /// The new Expenditure: the previous one moved halfway toward the estimate, or the
        /// estimate itself when there was none, in whole kcal.
        public let expenditure: Double
        /// The Targets in effect when the Check-in was worked out, if any.
        public let currentTargets: Targets?
        /// Expenditure plus the Goal's daily change, before the 200 kcal limit.
        public let uncappedCalories: Double
        /// The calorie target after the 200 kcal limit, with the floor applied.
        public let calorieTarget: CalorieTarget
        /// The proposed Targets, split by the Macro split at the Trend weight.
        public let targets: Targets

        /// Whether the 200 kcal limit held the calorie target back from the full change.
        public var isCapped: Bool { calorieTarget.proposed != uncappedCalories }
    }
}

/// How the user answered a Check-in.
public enum CheckInDecision: String, Hashable, Sendable {
    // Raw values are stored in the user database; never rename them.
    /// The proposed Targets apply from the Day the user accepted.
    case accepted
    /// The Targets stayed as they were.
    case declined
    /// There was too little data; Targets stayed as they were.
    case held
}

/// A Check-in the user answered.
public struct CheckInRecord: Hashable, Sendable {
    public let day: Day
    public let decision: CheckInDecision
    /// The Day the user answered, which can be later than ``day`` for a missed Check-in.
    public let answeredOn: Day
    /// The Expenditure the Check-in worked out, or `nil` when it was held.
    public let expenditure: Double?
    /// The Targets it proposed, or `nil` when it was held.
    public let proposedTargets: Targets?

    public init(day: Day, decision: CheckInDecision, answeredOn: Day, expenditure: Double?, proposedTargets: Targets?) {
        self.day = day
        self.decision = decision
        self.answeredOn = answeredOn
        self.expenditure = expenditure
        self.proposedTargets = proposedTargets
    }
}

/// Where the user stands with Check-ins today.
public enum CheckInStatus: Hashable, Sendable {
    /// Nothing to start from: setup hasn't run and nothing has been logged yet.
    case notStarted
    /// The first Check-in waits 14 days after setup or the first Log entry; it's on this Day.
    case waiting(until: Day)
    /// A Check-in is waiting for an answer: today's, or the latest one missed.
    case due(CheckIn)
    /// The last Check-in has been answered; the next is on `next`.
    case upToDate(last: CheckInRecord, next: Day)
}
