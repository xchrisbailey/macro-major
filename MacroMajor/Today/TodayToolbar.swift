import Foundation
import MacroMajorKit
import SwiftUI

/// The Today log's toolbars: the screens and Day actions above the log, and Day navigation
/// with Text log below it.
struct TodayToolbar: ToolbarContent {
    let summary: DaySummary?
    @Binding var day: Day
    let today: Day
    let calendar: Calendar
    let locale: Locale
    let onEditTargets: () -> Void
    let onShowWeight: () -> Void
    let onShowSettings: () -> Void
    let onCopyDay: () -> Void
    let onShowSavedMeals: () -> Void
    let onMarkDay: (DayMark?) -> Void
    let onShowTextLog: () -> Void

    var body: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button("Targets", systemImage: "target", action: onEditTargets)
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button("Weight", systemImage: "scalemass", action: onShowWeight)
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button("Settings", systemImage: "gearshape", action: onShowSettings)
        }
        ToolbarItem(placement: .secondaryAction) {
            Button("Copy Day to another Day", systemImage: "doc.on.doc", action: onCopyDay)
                .disabled(summary?.isEmpty ?? true)
        }
        ToolbarItem(placement: .secondaryAction) {
            Button("Saved meals", systemImage: "fork.knife", action: onShowSavedMeals)
        }
        ToolbarItem(placement: .secondaryAction) {
            DayMarkButton(summary: summary, onMark: onMarkDay)
        }
        DayNavigationToolbar(day: $day, today: today, calendar: calendar)
        // Hidden, not disabled, when the on-device model isn't ready: no dead ends.
        if TextLogAvailability.isAvailable(in: locale) {
            // Day navigation adds its own flexible spacer before Today when it shows it.
            ToolbarSpacer(day == today ? .flexible : .fixed, placement: .bottomBar)
            ToolbarItem(placement: .bottomBar) {
                Button("Text Log", systemImage: "text.bubble", action: onShowTextLog)
            }
        }
    }
}
