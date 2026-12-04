import Foundation
import MacroMajorKit

/// A barcode that couldn't be looked up because Open Food Facts couldn't be asked.
struct LookupFailure: Equatable {
    let barcode: Barcode
    let title: LocalizedStringResource
    let message: LocalizedStringResource

    init(barcode: Barcode, error: any Error) {
        self.barcode = barcode
        switch error {
        case OpenFoodFactsError.rateLimited(let retryAt), OpenFoodFactsError.unavailable(let retryAt):
            title = "Open Food Facts is busy"
            message = LocalizedStringResource(
                "Try again after \(retryAt, format: .dateTime.hour().minute()), or add this food yourself.",
                comment: "Lookup failed because Open Food Facts was busy; the placeholder is a time of day, such as 6:33 PM"
            )
        case let error as URLError where Self.offlineCodes.contains(error.code):
            title = "You're offline"
            message = "This barcode isn't on your phone yet. Connect to look it up, or add this food yourself."
        default:
            title = "Can't look up this barcode"
            message = "Open Food Facts didn't answer. Try again, or add this food yourself."
        }
    }

    private static let offlineCodes: Set<URLError.Code> = [
        .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff, .timedOut,
        .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed,
    ]
}
