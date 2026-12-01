import Foundation
import MacroMajorKit

/// One Measure row in the Custom food form. The id is made when the row is added, so rows
/// keep their identity while the user edits names.
struct MeasureDraft: Identifiable, Equatable {
    let id = UUID()
    var name = ""
    var grams: Double?

    init() {}

    init(_ measure: Measure) {
        name = measure.name
        grams = measure.grams
    }

    var isBlank: Bool {
        name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && grams == nil
    }

    var measure: Measure? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let grams else { return nil }
        return Measure(name: trimmed, grams: grams)
    }
}
