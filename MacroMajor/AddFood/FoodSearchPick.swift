import MacroMajorKit

/// What tapping a search result does: push a screen for the Food, or hand the Food back.
enum FoodSearchPick<Destination: Hashable> {
    /// Pushes `destination(food)` on the surrounding stack.
    case push((Food) -> Destination)
    /// Calls back with the Food, for pickers that return to where they came from.
    case choose((Food) -> Void)
}

extension FoodSearchPick where Destination == Food {
    /// Pushes the Food itself; the stack registers a destination for `Food`.
    static var pushFood: FoodSearchPick<Food> { .push { $0 } }
}

extension FoodSearchPick where Destination == Never {
    static func chooseFood(_ choose: @escaping (Food) -> Void) -> FoodSearchPick<Never> {
        .choose(choose)
    }
}
