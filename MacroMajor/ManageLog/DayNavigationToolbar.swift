import MacroMajorKit
import SwiftUI

/// The bottom bar that moves the log between Days: back, a date picker, forward, and a way
/// back to today.
struct DayNavigationToolbar: ToolbarContent {
    @Binding var day: Day
    let today: Day
    let calendar: Calendar

    var body: some ToolbarContent {
        ToolbarItemGroup(placement: .bottomBar) {
            Button("Previous Day", systemImage: "chevron.backward", action: showPreviousDay)
            DayDatePicker(day: $day, calendar: calendar)
            Button("Next Day", systemImage: "chevron.forward", action: showNextDay)
        }
        if day != today {
            ToolbarSpacer(.flexible, placement: .bottomBar)
            ToolbarItem(placement: .bottomBar) {
                // The word reads better than any symbol; the symbol is for overflow menus.
                Button("Today", systemImage: "calendar", action: showToday)
                    .labelStyle(.titleOnly)
            }
        }
    }

    private func showPreviousDay() {
        day = day.adding(days: -1, calendar: calendar)
    }

    private func showNextDay() {
        day = day.adding(days: 1, calendar: calendar)
    }

    private func showToday() {
        day = today
    }
}
