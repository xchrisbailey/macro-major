import MacroMajorKit

extension Logbook {
    /// A throwaway Logbook with a typical day's Targets and Quick adds, for previews.
    static func preview(withTargets: Bool = true, withEntries: Bool = true) -> Logbook {
        do {
            let logbook = Logbook(database: try .inMemory())
            if withTargets {
                try logbook.setTargets(Targets(calories: 2200, protein: 160, carbs: 220, fat: 70), from: logbook.today)
            }
            if withEntries {
                try logbook.quickAdd(Macros(calories: 420, protein: 32, carbs: 48, fat: 11), name: "Oats and whey", to: .breakfast, on: logbook.today)
                try logbook.quickAdd(Macros(calories: 650, protein: 40, carbs: 55, fat: 28), name: "Burrito bowl", to: .lunch, on: logbook.today)
                try logbook.quickAdd(Macros(calories: 180, protein: 4, carbs: 22, fat: 9.5), to: .lunch, on: logbook.today)
            }
            return logbook
        } catch {
            fatalError("Couldn't build the preview Logbook: \(error)")
        }
    }
}
