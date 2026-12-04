import Bedrock
import MacroMajorKit
import SwiftUI

/// The log itself: what's left of the Day's Targets, then its four Meals.
struct TodayLogList: View {
    let logbook: Logbook
    let day: Day
    let today: Day
    let summary: DaySummary?
    let isWide: Bool
    let logAgainTitle: LocalizedStringResource
    let onEditTargets: () -> Void
    let onAddFood: (Meal) -> Void
    let onQuickAdd: (Meal) -> Void
    let onEditEntry: (LogEntry) -> Void
    let onLogAgain: (LogEntry) -> Void
    let onDelete: (LogEntry) -> Void
    let onCopy: (Meal) -> Void
    let onSave: (Meal) -> Void

    var body: some View {
        List {
            Section {
                RemainingSummary(summary: summary, isToday: day == today, onSetTargets: onEditTargets)
                if let summary, DayMarkNote.applies(to: summary) {
                    DayMarkNote(summary: summary)
                }
            }
            .listRowBackground(Colors.bgSurface)

            ForEach(Meal.allCases) { meal in
                MealSection(
                    meal: meal,
                    entries: summary?.entries(in: meal) ?? [],
                    totals: summary?.totals(in: meal) ?? .zero,
                    logAgainTitle: logAgainTitle,
                    onAddFood: { onAddFood(meal) },
                    onQuickAdd: { onQuickAdd(meal) },
                    onEdit: onEditEntry,
                    onLogAgain: onLogAgain,
                    onDelete: onDelete,
                    onCopy: { onCopy(meal) },
                    onSave: { onSave(meal) }
                )
            }
        }
        .scrollContentBackground(.hidden)
        .background(Colors.bg)
        .dashboard(isWide: isWide) {
            DashboardPanel(logbook: logbook, day: day, summary: summary)
        }
    }
}
