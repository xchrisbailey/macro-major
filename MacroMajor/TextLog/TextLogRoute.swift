import MacroMajorKit

/// Screens pushed inside the Text log sheet.
enum TextLogRoute: Hashable {
    /// Fix one proposed entry's Food, Portion or Meal.
    case entry(ProposedLogEntry.ID)
    /// Pick a different Food for one proposed entry.
    case chooseFood(ProposedLogEntry.ID)
}
