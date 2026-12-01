import Foundation
import MacroMajorKit

extension Day {
    /// "Today", "Yesterday" or "Tomorrow" near `today`, otherwise the weekday and date,
    /// with the year only when it isn't `today`'s.
    func title(relativeTo today: Day, calendar: Calendar) -> String {
        switch self {
        case today:
            return String(localized: "Today")
        case today.adding(days: -1, calendar: calendar):
            return String(localized: "Yesterday")
        case today.adding(days: 1, calendar: calendar):
            return String(localized: "Tomorrow")
        default:
            var style = Date.FormatStyle.dateTime.weekday(.abbreviated).month(.abbreviated).day()
            if year != today.year {
                style = style.year()
            }
            style.calendar = calendar
            style.timeZone = calendar.timeZone
            return startDate(in: calendar).formatted(style)
        }
    }
}
