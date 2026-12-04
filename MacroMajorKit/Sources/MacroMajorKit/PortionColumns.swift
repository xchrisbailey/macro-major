import Foundation
import GRDB

/// How a Portion is stored: a kind, an amount in that kind's unit, and the Measure for a
/// count of one.
struct PortionColumns {
    // Kinds are stored in the user database; never rename them.
    var kind: String
    var amount: Double
    var measure: Measure?

    init(kind: String, amount: Double, measure: Measure?) {
        self.kind = kind
        self.amount = amount
        self.measure = measure
    }

    init(_ portion: Portion) {
        switch portion {
        case .grams(let grams): self.init(kind: "grams", amount: grams, measure: nil)
        case .ounces(let ounces): self.init(kind: "ounces", amount: ounces, measure: nil)
        case .measure(let measure, let count): self.init(kind: "measure", amount: count, measure: measure)
        }
    }

    var portion: Portion? {
        switch (kind, measure) {
        case ("grams", nil): .grams(amount)
        case ("ounces", nil): .ounces(amount)
        case ("measure", let measure?): .measure(measure, count: amount)
        default: nil
        }
    }
}
