import Foundation

/// The edge between the app and the system's asset-pack manager (ADR 0001). The app
/// implements it with Background Assets; tests use a fake. Kept free of Background Assets
/// types so the Kit builds and tests on macOS.
@MainActor
public protocol BrandedFoodsPackSource: AnyObject, Sendable {
    /// Where the index file is when the asset pack is on the phone, else `nil`. A refreshed
    /// pack can live at a different path, so this is asked again after every download.
    /// Nonisolated and async because the system copies the file out of the pack on every
    /// call, which must not happen on the main actor.
    nonisolated func localIndexURL() async -> URL?
    /// Returns once the asset pack is on the phone, downloading it if needed.
    func download() async throws
    /// Downloads a newer version of the asset pack if there is one, returning once it's on
    /// the phone. Returns whether there was one.
    func downloadUpdate() async throws -> Bool
    /// Status updates for the asset pack. The system may end the sequence once a download
    /// has finished.
    func updates() -> AsyncStream<BrandedFoodsPackUpdate>
}
