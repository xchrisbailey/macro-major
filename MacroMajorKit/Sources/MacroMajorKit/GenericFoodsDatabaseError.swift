import Foundation
import GRDB

public enum GenericFoodsDatabaseError: Error, Hashable, Sendable {
    /// The file was built for a different version of the app.
    case unsupportedSchemaVersion(String?)
}
