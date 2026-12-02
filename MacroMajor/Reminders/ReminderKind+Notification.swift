import Foundation
import MacroMajorKit

extension ReminderKind {
    nonisolated var notificationTitle: String {
        switch self {
        case .weighIn: String(localized: "Time to weigh in", comment: "Title of the daily weigh-in reminder notification.")
        case .checkIn: String(localized: "Your Check-in is ready", comment: "Title of the weekly Check-in reminder notification.")
        }
    }

    nonisolated var notificationBody: String {
        switch self {
        case .weighIn: String(localized: "Log today's Weigh-in to keep your Trend weight current.", comment: "Body of the daily weigh-in reminder notification.")
        case .checkIn: String(localized: "See your new Expenditure and what it means for your Targets.", comment: "Body of the weekly Check-in reminder notification.")
        }
    }
}
