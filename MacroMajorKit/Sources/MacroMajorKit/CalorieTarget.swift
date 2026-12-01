/// A Day's calorie target from Expenditure and the Goal, held at a safe floor.
///
/// The floor is 1,200 kcal or resting energy (Mifflin-St Jeor without the activity
/// factor), whichever is higher. A Goal that asks for less keeps its weekly rate as chosen;
/// the target is raised to the floor and the rate won't be reached.
public struct CalorieTarget: Hashable, Sendable {
    /// The least calories the app sets as a target for anyone.
    public static let minimum = 1200.0

    /// Calories before the floor: Expenditure plus the Goal's daily change, after any cap.
    public let proposed: Double
    /// The least calories this target may be, in whole kcal.
    public let floor: Double

    /// `restingEnergy` is `nil` when it's unknown (setup never ran); then only the
    /// 1,200 kcal minimum applies.
    public init(proposed: Double, restingEnergy: Double?) {
        self.proposed = proposed
        floor = max(Self.minimum, (restingEnergy ?? 0).rounded(.up))
    }

    public var calories: Double { max(proposed, floor) }

    /// Whether the floor raised the target, so the Goal's weekly rate won't be reached.
    public var isRaisedToFloor: Bool { proposed < floor }
}
