import Bedrock
import MacroMajorKit
import SwiftUI

/// One Meal's Log entries, its calories, and ways to add to it, change it, copy it or save it as a Saved meal.
struct MealSection: View {
    let meal: Meal
    let entries: [LogEntry]
    let totals: Macros
    /// "Log again" or "Log again today", depending on the Day shown.
    let logAgainTitle: LocalizedStringResource
    let onAddFood: () -> Void
    let onQuickAdd: () -> Void
    let onEdit: (LogEntry) -> Void
    let onLogAgain: (LogEntry) -> Void
    let onDelete: (LogEntry) -> Void
    let onCopy: () -> Void
    let onSave: () -> Void

    var body: some View {
        Section {
            ForEach(entries) { entry in
                Button {
                    onEdit(entry)
                } label: {
                    LogEntryRow(entry: entry)
                }
                .accessibilityHint(Text("Edits this Log entry"))
                .swipeActions(edge: .leading) {
                    Button(logAgainTitle, systemImage: "arrow.clockwise") {
                        onLogAgain(entry)
                    }
                    .tint(Colors.primary)
                }
                .swipeActions(edge: .trailing) {
                    Button("Delete", systemImage: "trash", role: .destructive) {
                        onDelete(entry)
                    }
                }
                .contextMenu {
                    Button("Edit", systemImage: "pencil") {
                        onEdit(entry)
                    }
                    Button(logAgainTitle, systemImage: "arrow.clockwise") {
                        onLogAgain(entry)
                    }
                    Button("Delete", systemImage: "trash", role: .destructive) {
                        onDelete(entry)
                    }
                }
            }
            Button("Add food", systemImage: "magnifyingglass", action: onAddFood)
                .bedrockType(.body)
                .accessibilityLabel(Text("Add food to \(meal.title)"))
            Button("Quick add", systemImage: "plus", action: onQuickAdd)
                .bedrockType(.body)
                .accessibilityLabel(Text("Quick add to \(meal.title)"))
            if !entries.isEmpty {
                Button("Copy to another Day", systemImage: "doc.on.doc", action: onCopy)
                    .bedrockType(.body)
                    .accessibilityLabel(Text("Copy \(meal.title) to another Day"))
                Button("Save as Saved meal", systemImage: "fork.knife", action: onSave)
                    .bedrockType(.body)
                    .accessibilityLabel(Text("Save \(meal.title) as a Saved meal"))
            }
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
        MealSection(meal: .lunch, entries: summary?.entries(in: .lunch) ?? [], totals: summary?.totals(in: .lunch) ?? .zero, logAgainTitle: "Log again", onAddFood: {}, onQuickAdd: {}, onEdit: { _ in }, onLogAgain: { _ in }, onDelete: { _ in }, onCopy: {}, onSave: {})
        MealSection(meal: .dinner, entries: [], totals: .zero, logAgainTitle: "Log again", onAddFood: {}, onQuickAdd: {}, onEdit: { _ in }, onLogAgain: { _ in }, onDelete: { _ in }, onCopy: {}, onSave: {})
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    let summary = try? logbook.summary(for: logbook.today)
    List {
        MealSection(meal: .lunch, entries: summary?.entries(in: .lunch) ?? [], totals: summary?.totals(in: .lunch) ?? .zero, logAgainTitle: "Log again today", onAddFood: {}, onQuickAdd: {}, onEdit: { _ in }, onLogAgain: { _ in }, onDelete: { _ in }, onCopy: {}, onSave: {})
        MealSection(meal: .dinner, entries: [], totals: .zero, logAgainTitle: "Log again", onAddFood: {}, onQuickAdd: {}, onEdit: { _ in }, onLogAgain: { _ in }, onDelete: { _ in }, onCopy: {}, onSave: {})
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
