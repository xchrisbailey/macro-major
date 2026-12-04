/// How much of a Food was eaten: a weight in grams or ounces, or a count of a Measure.
public enum Portion: Hashable, Sendable {
    case grams(Double)
    case ounces(Double)
    /// `count` of `measure`, such as 1.5 × "cup, chopped".
    case measure(Measure, count: Double)

    /// The international avoirdupois ounce.
    public static let gramsPerOunce = 28.349523125

    public var grams: Double {
        switch self {
        case .grams(let grams): grams
        case .ounces(let ounces): ounces * Self.gramsPerOunce
        case .measure(let measure, let count): measure.grams * count
        }
    }

    public var unit: PortionUnit {
        switch self {
        case .grams: .grams
        case .ounces: .ounces
        case .measure(let measure, _): .measure(measure)
        }
    }

    /// The number of the Portion's unit: grams, ounces or the Measure's count.
    public var amount: Double {
        switch self {
        case .grams(let amount), .ounces(let amount), .measure(_, let amount): amount
        }
    }

    /// An amount a person could have eaten: finite and above zero, in a unit that weighs something.
    var isValidAmount: Bool {
        amount.isFinite && amount > 0 && grams.isFinite && grams > 0
    }
}
