import Foundation

/// How many Days back the weight chart shows.
enum ChartRange: CaseIterable, Identifiable, Hashable {
    case month
    case quarter
    case year
    case all

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .month: "1M"
        case .quarter: "3M"
        case .year: "1Y"
        case .all: "All"
        }
    }

    var accessibilityTitle: LocalizedStringResource {
        switch self {
        case .month: "1 month"
        case .quarter: "3 months"
        case .year: "1 year"
        case .all: "All time"
        }
    }

    /// Days shown before today, or `nil` for everything.
    var days: Int? {
        switch self {
        case .month: 30
        case .quarter: 90
        case .year: 365
        case .all: nil
        }
    }
}
