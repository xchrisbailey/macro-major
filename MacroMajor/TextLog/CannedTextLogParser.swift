#if DEBUG
import MacroMajorKit

/// Fixed items for previews and simulator checks where the on-device model can't run. They
/// cover a bare count, a Measure, a Meal named in the sentence and an item search won't find.
nonisolated struct CannedTextLogParser: TextLogParser {
    func items(in text: String) async throws -> [TextLogItem] {
        [
            TextLogItem(name: "eggs", quantity: 2, preparation: "scrambled"),
            TextLogItem(name: "sourdough bread", quantity: 1, unit: "slice"),
            TextLogItem(name: "flat white", quantity: 1),
            TextLogItem(name: "banana", quantity: 1, meal: .snacks),
        ]
    }
}
#endif
