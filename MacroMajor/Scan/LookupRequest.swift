import Foundation
import MacroMajorKit

/// One attempt to look up a barcode; a fresh id lets "Try Again" rerun the same barcode.
struct LookupRequest: Equatable {
    let barcode: Barcode
    let id = UUID()
}
