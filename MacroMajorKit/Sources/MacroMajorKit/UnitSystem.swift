import Foundation

/// How the user reads body weight and height. Storage is always metric.
public enum UnitSystem: String, CaseIterable, Identifiable, Hashable, Sendable {
    // Raw values are stored in the user database; never rename them.
    case metric
    case imperial

    public var id: Self { self }

    /// Kilograms or pounds.
    public var bodyWeightUnit: UnitMass {
        switch self {
        case .metric: .kilograms
        case .imperial: .pounds
        }
    }

    /// Centimetres or inches; imperial heights read as feet and inches.
    public var heightUnit: UnitLength {
        switch self {
        case .metric: .centimeters
        case .imperial: .inches
        }
    }

    /// A starting guess before the user chooses: imperial where the locale measures in
    /// pounds and feet (the US and UK), metric elsewhere.
    public init(locale: Locale) {
        switch locale.measurementSystem {
        case .us, .uk: self = .imperial
        default: self = .metric
        }
    }
}
