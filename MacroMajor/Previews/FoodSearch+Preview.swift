import MacroMajorKit

extension FoodSearch {
    /// Searches `logbook`'s history and the bundled Generic foods, for previews.
    static func preview(logbook: Logbook) -> FoodSearch {
        FoodSearch(logbook: logbook, genericFoods: .bundled())
    }
}
