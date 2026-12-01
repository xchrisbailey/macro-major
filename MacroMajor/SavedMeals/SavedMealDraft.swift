import Foundation
import MacroMajorKit

/// A Saved meal open in the editor: a new one (possibly from a logged Meal) or an existing one.
struct SavedMealDraft: Identifiable {
    var savedMeal: SavedMeal
    let isNew: Bool

    var id: SavedMeal.ID { savedMeal.id }

    /// A new, empty Saved meal.
    static func new() -> SavedMealDraft {
        SavedMealDraft(savedMeal: SavedMeal(name: "", items: []), isNew: true)
    }

    /// A new Saved meal holding a logged Meal's `entries`, still to be named.
    static func from(_ entries: [LogEntry]) -> SavedMealDraft {
        SavedMealDraft(savedMeal: SavedMeal(name: "", items: entries.map(SavedMeal.Item.init)), isNew: true)
    }
}
