import Foundation
import GRDB

public enum BrandedFoodsIndexError: Error, Hashable, Sendable {
    /// The file was built for a different version of the app.
    case unsupportedSchemaVersion(String?)
}
