/// The unit a Portion counts in.
public enum PortionUnit: Hashable, Sendable {
    case grams
    case ounces
    case measure(Measure)

    /// `amount` of this unit.
    public func portion(_ amount: Double) -> Portion {
        switch self {
        case .grams: .grams(amount)
        case .ounces: .ounces(amount)
        case .measure(let measure): .measure(measure, count: amount)
        }
    }
}
