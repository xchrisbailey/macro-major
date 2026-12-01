import Foundation
import MacroMajorKit

extension Logbook {
    /// A throwaway Logbook with a typical day's Targets, Quick adds and Foods logged in a
    /// Measure and in ounces, for previews.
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
                if let tablespoon = Food.previewHummus.measures.first {
                    try logbook.log(.previewHummus, portion: .measure(tablespoon, count: 2.5), to: .lunch, on: logbook.today)
                }
                try logbook.log(.previewBanana, portion: .ounces(4), to: .snacks, on: logbook.today)
            }
            return logbook
        } catch {
            fatalError("Couldn't build the preview Logbook: \(error)")
        }
    }
}

extension Logbook {
    /// A throwaway Logbook with about two months of morning Weigh-ins trending down, with a
    /// few skipped days and one day weighed twice, for previews.
    static func previewWithWeighIns() -> Logbook {
        do {
            let logbook = Logbook(database: try .inMemory())
            let start = logbook.today.adding(days: -60, calendar: logbook.calendar).startDate(in: logbook.calendar)
            for offset in 0...60 where offset % 9 != 4 {
                // Deterministic day-to-day noise of up to ±0.8 kg around a 0.05 kg/day loss.
                let noise = sin(Double(offset) * 1.7) * 0.8
                let kilograms = 84 - Double(offset) * 0.05 + noise
                let morning = logbook.calendar.date(byAdding: DateComponents(day: offset, hour: 7), to: start) ?? start
                try logbook.logWeighIn(Measurement(value: kilograms, unit: .kilograms), at: morning)
                if offset == 58 {
                    let evening = logbook.calendar.date(byAdding: .hour, value: 12, to: morning) ?? morning
                    try logbook.logWeighIn(Measurement(value: kilograms + 1.1, unit: .kilograms), at: evening)
                }
            }
            return logbook
        } catch {
            fatalError("Couldn't build the preview Logbook: \(error)")
        }
    }
}
