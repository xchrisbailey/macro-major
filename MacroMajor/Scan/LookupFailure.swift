import Foundation
import MacroMajorKit

/// A barcode that couldn't be looked up because Open Food Facts couldn't be asked.
struct LookupFailure: Equatable {
    let barcode: Barcode
    let title: LocalizedStringResource
    let message: String

    init(barcode: Barcode, error: any Error) {
        self.barcode = barcode
        switch error {
        case OpenFoodFactsError.rateLimited(let retryAt), OpenFoodFactsError.unavailable(let retryAt):
            title = "Open Food Facts is busy"
            message = String(
                localized: "Try again after \(retryAt.formatted(date: .omitted, time: .shortened)), or add this food yourself."
            )
        case let error as URLError where Self.offlineCodes.contains(error.code):
            title = "You're offline"
            message = String(localized: "This barcode isn't on your phone yet. Connect to look it up, or add this food yourself.")
        default:
            title = "Can't look up this barcode"
            message = String(localized: "Open Food Facts didn't answer. Try again, or add this food yourself.")
        }
    }

    private static let offlineCodes: Set<URLError.Code> = [
        .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff, .timedOut,
        .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed,
    ]
}
