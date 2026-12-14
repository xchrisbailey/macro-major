import Foundation
import MacroMajorKit

/// A parsed Log link waiting for its confirmation sheet. Identified so a second link
/// replaces the first rather than being ignored.
struct IncomingLogLink: Identifiable {
    let id = UUID()
    let link: LogLink
}
