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

    private let manager = AssetPackManager.shared

    func localIndexURL() -> URL? {
        // Packs share one namespace, so the file is found by its path within the pack. The
        // manager throws when no downloaded pack has it.
        if let url = try? manager.url(for: FilePath(BrandedFoodsIndex.fileName)),
           FileManager.default.fileExists(atPath: url.path) {
            return url
        }
        #if DEBUG
        return BrandedFoodsIndex.developmentCopyIfPresent
        #else
        return nil
        #endif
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

    func checkForUpdates() async throws {
        // Updates found here download in the background and arrive through `updates()`.
        _ = try await manager.checkForUpdates()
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
