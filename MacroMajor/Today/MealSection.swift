import Bedrock
import MacroMajorKit
import SwiftUI

/// One Meal's Log entries, its calories, and ways to add a Food or a Quick add to it.
struct MealSection: View {
    let meal: Meal
    let entries: [LogEntry]
    let totals: Macros
    let onAddFood: () -> Void
    let onQuickAdd: () -> Void

    var body: some View {
        Section {
            ForEach(entries) { entry in
                LogEntryRow(entry: entry)
            }
            Button("Add food", systemImage: "magnifyingglass", action: onAddFood)
                .bedrockType(.body)
                .accessibilityLabel(Text("Add food to \(meal.title)"))
            Button("Quick add", systemImage: "plus", action: onQuickAdd)
                .bedrockType(.body)
                .accessibilityLabel(Text("Quick add to \(meal.title)"))
        } header: {
            MealSectionHeader(meal: meal, calories: entries.isEmpty ? nil : totals.calories)
        }
        .listRowBackground(Colors.bgSurface)
    }
}

#Preview("Light") {
    let logbook = Logbook.preview()
    let summary = try? logbook.summary(for: logbook.today)
    List {
        MealSection(meal: .lunch, entries: summary?.entries(in: .lunch) ?? [], totals: summary?.totals(in: .lunch) ?? .zero, onAddFood: {}, onQuickAdd: {})
        MealSection(meal: .dinner, entries: [], totals: .zero, onAddFood: {}, onQuickAdd: {})
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    let summary = try? logbook.summary(for: logbook.today)
    List {
        MealSection(meal: .lunch, entries: summary?.entries(in: .lunch) ?? [], totals: summary?.totals(in: .lunch) ?? .zero, onAddFood: {}, onQuickAdd: {})
        MealSection(meal: .dinner, entries: [], totals: .zero, onAddFood: {}, onQuickAdd: {})
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
