import MacroMajorKit

extension ProposedLogEntry {
    /// A proposal with a matched Measure, a weight, a unit the Food has no Measure for and an
    /// unmatched item, for previews.
    static let previews: [ProposedLogEntry] = [
        ProposedLogEntry(item: TextLogItem(name: "hummus", quantity: 2, unit: "tbsp"), food: .previewHummus, meal: .lunch),
        ProposedLogEntry(item: TextLogItem(name: "banana", quantity: 120, unit: "g"), food: .previewBanana, meal: .snacks),
        ProposedLogEntry(item: TextLogItem(name: "hummus", quantity: 1, unit: "cup"), food: .previewHummus, meal: .lunch),
        ProposedLogEntry(item: TextLogItem(name: "flat white", quantity: 1), food: nil, meal: .lunch),
    ]
}
