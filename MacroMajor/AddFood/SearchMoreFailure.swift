import Foundation
import MacroMajorKit

/// Why a "Search more" request didn't get an answer, worded so being rate-limited never reads
/// like "no results".
struct SearchMoreFailure: Equatable {
    let title: LocalizedStringResource
    let message: String
    let systemImage: String

    init(_ error: any Error) {
        switch error {
        case OpenFoodFactsError.rateLimited(let retryAt):
            title = "Too many searches for now"
            message = String(
                localized: "Open Food Facts allows a few searches a minute. Try again after \(retryAt.formatted(date: .omitted, time: .shortened)).",
                comment: "Search more was rate-limited; the placeholder is a time of day, such as 6:33 PM"
            )
            systemImage = "hourglass"
        case OpenFoodFactsError.unavailable(let retryAt):
            title = "Open Food Facts is busy"
            message = String(
                localized: "Its servers are overloaded. Try again after \(retryAt.formatted(date: .omitted, time: .shortened)).",
                comment: "Open Food Facts answered 503; the placeholder is a time of day, such as 6:33 PM"
            )
            systemImage = "hourglass"
        case let error as URLError where Self.offlineCodes.contains(error.code):
            title = "You're offline"
            message = String(localized: "Connect to the internet to search Open Food Facts.")
            systemImage = "wifi.slash"
        default:
            title = "Can't search Open Food Facts"
            message = String(localized: "It didn't answer as expected. Try again in a moment.")
            systemImage = "exclamationmark.triangle"
        }
    }

    private static let offlineCodes: Set<URLError.Code> = [
        .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff, .timedOut,
        .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed,
    ]
}
