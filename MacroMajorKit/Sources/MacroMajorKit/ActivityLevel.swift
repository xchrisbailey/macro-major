/// How active the user is day to day, as the multiplier applied to resting energy.
public enum ActivityLevel: String, CaseIterable, Identifiable, Codable, Hashable, Sendable {
    // Raw values are stored in the user database; never rename them.
    case sedentary
    case lightlyActive
    case moderatelyActive
    case veryActive
    case extremelyActive

    public var id: Self { self }

    /// The standard Harris-Benedict activity multipliers, used with Mifflin-St Jeor.
    public var factor: Double {
        switch self {
        case .sedentary: 1.2
        case .lightlyActive: 1.375
        case .moderatelyActive: 1.55
        case .veryActive: 1.725
        case .extremelyActive: 1.9
        }
    }
}
