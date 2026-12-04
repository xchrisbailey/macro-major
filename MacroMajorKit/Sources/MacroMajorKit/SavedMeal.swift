import Foundation

/// A named group of Foods and Portions that becomes several Log entries in one tap.
public struct SavedMeal: Identifiable, Hashable, Sendable {
    public let id: UUID
    public var name: String
    /// In the order they're logged.
    public var items: [Item]

    public init(id: UUID = UUID(), name: String, items: [Item]) {
        self.id = id
        self.name = name
        self.items = items
    }

    /// The calories and Macros of every item together.
    public var totals: Macros {
        items.reduce(.zero) { $0 + $1.nutrition.macros }
    }

    /// One Food at one Portion in a Saved meal, keeping the nutrition it had when it was
    /// saved, as a Log entry does (ADR 0003). An item with no Food is a Quick add.
    public struct Item: Identifiable, Hashable, Sendable {
        public let id: UUID
        public var food: FoodReference?
        public var name: String?
        /// `nil` for a Quick add.
        public var portion: Portion?
        public var nutrition: Nutrition

        public init(food: Food, portion: Portion) {
            self.init(id: UUID(), food: food.reference, name: food.name, portion: portion, nutrition: food.nutrition(for: portion))
        }

        /// A Quick add item: calories and Macros with no Food.
        public init(quickAdd macros: Macros, name: String? = nil) {
            self.init(id: UUID(), food: nil, name: name, portion: nil, nutrition: Nutrition(macros: macros))
        }

        /// The item a Log entry would be saved as: its Food, Portion and kept nutrition.
        public init(_ entry: LogEntry) {
            self.init(id: UUID(), food: entry.food, name: entry.name, portion: entry.portion, nutrition: entry.nutrition)
        }

        init(id: UUID, food: FoodReference?, name: String?, portion: Portion?, nutrition: Nutrition) {
            self.id = id
            self.food = food
            self.name = name
            self.portion = portion
            self.nutrition = nutrition
        }

        public var isQuickAdd: Bool { food == nil }

        /// This item at another Portion, with its kept nutrition rescaled; `nil` for a Quick
        /// add or a Portion nobody could have eaten.
        public func adjusted(to newPortion: Portion) -> Item? {
            guard let portion, portion.isValidAmount, newPortion.isValidAmount else { return nil }
            var adjusted = self
            adjusted.portion = newPortion
            adjusted.nutrition = nutrition.scaled(by: newPortion.grams / portion.grams)
            return adjusted
        }

        /// An item that can become a Log entry: a Portion someone could eat, or a Quick add
        /// with some valid calories or Macros.
        var isValid: Bool {
            if let portion {
                return food != nil && portion.isValidAmount && nutrition.macros.isValidAmount
            }
            return food == nil && nutrition.macros.isValidAmount && nutrition.macros != .zero
        }
    }
}
