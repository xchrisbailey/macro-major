import Foundation

/// A status update the system reports for the asset pack, including background refreshes.
public enum BrandedFoodsPackUpdate: Equatable, Sendable {
    case downloading(fractionCompleted: Double?)
    case finished
    case failed
}
