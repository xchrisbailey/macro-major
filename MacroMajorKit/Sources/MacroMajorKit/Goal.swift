import Foundation

/// Lose, maintain or gain weight, with a weekly rate.
public struct Goal: Hashable, Sendable {
    public enum Direction: String, CaseIterable, Identifiable, Codable, Hashable, Sendable {
        // Raw values are stored in the user database; never rename them.
        case lose
        case maintain
        case gain

        public var id: Self { self }
    }

    /// Roughly the energy in a kilogram of body weight. A rule of thumb; Check-ins correct
    /// whatever it gets wrong.
    public static let kilocaloriesPerKilogram = 7700.0

    public static let maintain = Goal(.maintain)

    public var direction: Direction
    /// How much to lose or gain each week. Always zero when maintaining.
    public var weeklyRate: Measurement<UnitMass> {
        get { direction == .maintain ? Measurement(value: 0, unit: .kilograms) : rate }
        set { rate = newValue.converted(to: .kilograms) }
    }

    private var rate: Measurement<UnitMass>

    public init(_ direction: Direction, weeklyRate: Measurement<UnitMass> = Measurement(value: 0, unit: .kilograms)) {
        self.direction = direction
        rate = weeklyRate.converted(to: .kilograms)
    }

    /// The calories a day to add to Expenditure for this Goal: negative to lose, positive
    /// to gain, zero to maintain.
    public var dailyEnergyChange: Double {
        let kilocaloriesPerDay = weeklyRate.converted(to: .kilograms).value * Self.kilocaloriesPerKilogram / 7
        switch direction {
        case .lose: return -kilocaloriesPerDay
        case .maintain: return 0
        case .gain: return kilocaloriesPerDay
        }
    }

    /// Losing or gaining needs a finite rate above zero.
    var isValid: Bool {
        let kilograms = weeklyRate.converted(to: .kilograms).value
        return direction == .maintain || (kilograms.isFinite && kilograms > 0)
    }

    public static func == (lhs: Goal, rhs: Goal) -> Bool {
        lhs.direction == rhs.direction && lhs.weeklyRate == rhs.weeklyRate
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(direction)
        hasher.combine(weeklyRate.converted(to: .kilograms).value)
    }
}
