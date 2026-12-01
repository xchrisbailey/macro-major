import Foundation
import MacroMajorKit

/// The setup calculator's fields as typed, in the user's units. Height and weight are
/// converted when the units change so nothing has to be typed again.
struct SetupDraft: Identifiable, Equatable {
    let id = UUID()
    var units: UnitSystem
    var sex: Sex?
    var age: Int?
    var heightCentimeters: Double?
    var heightFeet: Double?
    var heightInches: Double?
    /// Body weight in `units.bodyWeightUnit`.
    var weight: Double?
    var activityLevel: ActivityLevel?
    var goal: Goal

    init(units: UnitSystem) {
        self.units = units
        goal = .maintain
    }

    /// Starts from a previous setup, with height and weight in `answers.unitSystem`.
    init(_ answers: SetupAnswers) {
        units = answers.unitSystem
        sex = answers.sex
        age = answers.age
        activityLevel = answers.activityLevel
        goal = answers.goal
        setHeight(answers.height)
        weight = (answers.weight.converted(to: units.bodyWeightUnit).value * 10).rounded() / 10
    }

    var height: Measurement<UnitLength>? {
        switch units {
        case .metric:
            heightCentimeters.map { Measurement(value: $0, unit: .centimeters) }
        case .imperial:
            heightFeet.map { Measurement(value: $0 * 12 + (heightInches ?? 0), unit: .inches) }
        }
    }

    /// Complete answers, or `nil` while a field is still empty.
    var answers: SetupAnswers? {
        guard let sex, let age, let height, let weight, let activityLevel else { return nil }
        return SetupAnswers(
            sex: sex,
            age: age,
            height: height,
            weight: Measurement(value: weight, unit: units.bodyWeightUnit),
            activityLevel: activityLevel,
            goal: goal,
            unitSystem: units
        )
    }

    /// Re-expresses height and weight after the units changed from `oldUnits`.
    mutating func convertMeasurements(from oldUnits: UnitSystem) {
        guard oldUnits != units else { return }
        var previous = self
        previous.units = oldUnits
        if let height = previous.height {
            setHeight(height)
        }
        if let weight {
            let converted = Measurement(value: weight, unit: oldUnits.bodyWeightUnit).converted(to: units.bodyWeightUnit)
            self.weight = (converted.value * 10).rounded() / 10
        }
    }

    private mutating func setHeight(_ height: Measurement<UnitLength>) {
        switch units {
        case .metric:
            heightCentimeters = height.converted(to: .centimeters).value.rounded()
        case .imperial:
            let parts = FeetAndInches(height)
            heightFeet = Double(parts.feet)
            heightInches = Double(parts.inches)
        }
    }
}
