import Foundation
import MacroMajorKit

extension ReminderKind {
    nonisolated var notificationTitle: String {
        switch self {
        case .weighIn: String(localized: "Time to weigh in")
        case .checkIn: String(localized: "Your Check-in is ready")
        }
    }

    nonisolated var notificationBody: String {
        switch self {
        case .weighIn: String(localized: "Log today's Weigh-in to keep your Trend weight current.")
        case .checkIn: String(localized: "See your new Expenditure and what it means for your Targets.")
        }
    }
}
