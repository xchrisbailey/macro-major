import Foundation

/// Splits a sentence into items. The app's implementation uses Apple's on-device language
/// model; tests use a fake that returns fixed items.
public protocol TextLogParser: Sendable {
    func items(in text: String) async throws -> [TextLogItem]
}
