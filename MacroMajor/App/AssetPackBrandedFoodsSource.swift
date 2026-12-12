import BackgroundAssets
import Foundation
import MacroMajorKit
import OSLog
import System

/// The branded foods index's Apple-hosted asset pack, through Background Assets (ADR 0001).
/// The pack is built by `scripts/package-branded-foods.sh`; see docs/branded-foods-asset-pack.md.
final class AssetPackBrandedFoodsSource: BrandedFoodsPackSource {
    /// Must match `assetPackID` in `AssetPacks/BrandedFoods/manifest.json`.
    static let assetPackID = "BrandedFoods"

    private nonisolated let manager = AssetPackManager.shared

    /// `url(for:)` copies the file out of the pack on every call and the clone into Caches is
    /// file I/O too, so both run off the main actor, where they'd hang the first frame and
    /// each return to the app.
    @concurrent func localIndexURL() async -> URL? {
        // Packs share one namespace, so the file is found by its path within the pack. The
        // manager can return a path even when no downloaded pack has the file.
        if let packURL = try? manager.url(for: FilePath(BrandedFoodsIndex.fileName)),
           FileManager.default.fileExists(atPath: packURL.path(percentEncoded: false)) {
            do {
                return try Self.keepCopy(of: packURL)
            } catch {
                Logger.foodData.error("Can't copy the branded foods index out of its asset pack: \(error)")
            }
        }
        #if DEBUG
        return BrandedFoodsIndex.developmentCopyIfPresent
        #else
        return nil
        #endif
    }

    /// Where the app keeps its copies of the index while they're open. Filled on first use,
    /// off the main actor: copies from an earlier launch can't be open, so they're deleted
    /// then; ones opened in this launch stay until the next, since an open index may still be
    /// reading them.
    private nonisolated static let copiesFolder: URL = {
        let folder = URL.cachesDirectory.appending(path: "BrandedFoodsIndex")
        let fileManager = FileManager.default
        try? fileManager.removeItem(at: folder)
        try? fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }()

    /// Background Assets hands out a new staging copy of the file on every `url(for:)` call
    /// and replaces the previous one, and an index still reading the replaced file fails its
    /// full-text searches (seen on the Simulator right after a download finished). So each
    /// index opens its own clone, which on APFS shares the pack's storage.
    private nonisolated static func keepCopy(of packURL: URL) throws -> URL {
        let copy = copiesFolder.appending(path: "\(UUID().uuidString).sqlite")
        // The system can purge Caches while the app runs, and the folder is only made once.
        try FileManager.default.createDirectory(at: copiesFolder, withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: packURL, to: copy)
        return copy
    }

    func download() async throws {
        #if DEBUG
        // The Simulator and local builds have no Apple-hosted pack; a development copy stands in.
        if BrandedFoodsIndex.developmentCopyIfPresent != nil { return }
        #endif
        let assetPack = try await assetPack()
        if #available(iOS 26.4, *) {
            try await manager.ensureLocalAvailability(of: assetPack, requireLatestVersion: false)
        } else {
            try await manager.ensureLocalAvailability(of: assetPack)
        }
    }

    func downloadUpdate() async throws -> Bool {
        // `checkForUpdates()` schedules the download itself; asking for the latest version
        // on top of that cancels and reschedules it, which then fails as "already
        // scheduled". So wait for its status updates instead, subscribed first so the
        // early ones aren't missed.
        let statusUpdates = manager.statusUpdates(forAssetPackWithID: Self.assetPackID)
        let (updatingIDs, _) = try await manager.checkForUpdates()
        guard updatingIDs.contains(Self.assetPackID) else { return false }
        for await update in statusUpdates {
            switch update {
            case .finished:
                return true
            case .failed(_, let error):
                throw error
            default:
                continue
            }
        }
        return false
    }

    func updates() -> AsyncStream<BrandedFoodsPackUpdate> {
        let systemUpdates = manager.statusUpdates(forAssetPackWithID: Self.assetPackID)
        return AsyncStream { continuation in
            let task = Task {
                for await update in systemUpdates {
                    switch update {
                    case .began:
                        continuation.yield(.downloading(fractionCompleted: nil))
                    case .paused:
                        continue
                    case .downloading(_, let progress):
                        continuation.yield(.downloading(fractionCompleted: progress.fractionCompleted))
                    case .finished:
                        continuation.yield(.finished)
                    case .failed(_, let error):
                        Logger.foodData.error("The branded foods asset pack failed to download: \(error)")
                        continuation.yield(.failed)
                    @unknown default:
                        continue
                    }
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    #if DEBUG
    /// Deletes the downloaded pack, so the first download can be tried again:
    /// `-debugRemoveBrandedFoodsPack YES`.
    func removeDownloadedPack() async {
        do {
            try await manager.remove(assetPackWithID: Self.assetPackID)
        } catch {
            Logger.foodData.error("Can't remove the branded foods asset pack: \(error)")
        }
    }
    #endif

    private func assetPack() async throws -> AssetPack {
        if #available(iOS 27, *) {
            guard let assetPack = try await manager.manifest.assetPack(withID: Self.assetPackID) else {
                throw ManagedBackgroundAssetsError.assetPackNotFound(withID: Self.assetPackID)
            }
            return assetPack
        }
        return try await manager.assetPack(withID: Self.assetPackID)
    }
}
