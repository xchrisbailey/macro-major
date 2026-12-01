import Foundation

// Units are shown as provided: a log in grams and kcal must never be converted to the
// locale's ounces or Calories.
extension FormatStyle where Self == Measurement<UnitMass>.FormatStyle {
    static var grams: Self {
        .measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(0...1)))
    }
}

extension FormatStyle where Self == Measurement<UnitMass>.FormatStyle {
    /// Sodium, in whole milligrams.
    static var milligrams: Self {
        .measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(0)))
    }
}

extension FormatStyle where Self == Measurement<UnitMass>.FormatStyle {
    /// A Portion in ounces, as typed.
    static var ounces: Self {
        .measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .portionCount)
    }
}

extension FormatStyle where Self == Measurement<UnitEnergy>.FormatStyle {
    static var kilocalories: Self {
        .measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(0)))
    }
}

extension Double {
    var grams: Measurement<UnitMass> { Measurement(value: self, unit: .grams) }
    var milligrams: Measurement<UnitMass> { Measurement(value: self, unit: .milligrams) }
    var ounces: Measurement<UnitMass> { Measurement(value: self, unit: .ounces) }
    var kilocalories: Measurement<UnitEnergy> { Measurement(value: self, unit: .kilocalories) }
}
