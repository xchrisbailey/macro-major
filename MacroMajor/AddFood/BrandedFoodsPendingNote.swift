import MacroMajorKit
import SwiftUI

/// What search says about Branded foods while their asset pack isn't on the phone.
struct BrandedFoodsPendingNote {
    let title: LocalizedStringResource
    let message: LocalizedStringResource
    let systemImage: String
}

extension BrandedFoodsState {
    /// `nil` before the first look and once Branded foods can be searched.
    var pendingNote: BrandedFoodsPendingNote? {
        switch self {
        case .unknown, .available:
            nil
        case .downloading:
            BrandedFoodsPendingNote(
                title: "Still downloading",
                message: "Branded foods show up here once they've finished downloading.",
                systemImage: "arrow.down.circle"
            )
        case .notDownloaded:
            BrandedFoodsPendingNote(
                title: "Not downloaded yet",
                message: "Branded foods download the next time you open Macro Major while online.",
                systemImage: "icloud.and.arrow.down"
            )
        }
    }
}
