import Bedrock
import MacroMajorKit
import SwiftUI

/// One Meal's Log entries, its calories, and a way to Quick add to it.
struct MealSection: View {
    let meal: Meal
    let entries: [LogEntry]
    let totals: Macros
    let onQuickAdd: () -> Void

    var body: some View {
        Section {
            ForEach(entries) { entry in
                LogEntryRow(entry: entry)
            }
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
        MealSection(meal: .lunch, entries: summary?.entries(in: .lunch) ?? [], totals: summary?.totals(in: .lunch) ?? .zero, onQuickAdd: {})
        MealSection(meal: .dinner, entries: [], totals: .zero, onQuickAdd: {})
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    let summary = try? logbook.summary(for: logbook.today)
    List {
        MealSection(meal: .lunch, entries: summary?.entries(in: .lunch) ?? [], totals: summary?.totals(in: .lunch) ?? .zero, onQuickAdd: {})
        MealSection(meal: .dinner, entries: [], totals: .zero, onQuickAdd: {})
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
