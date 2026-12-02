import Foundation
import Observation
import os

/// Whether the branded foods index can be searched yet.
public enum BrandedFoodsState: Equatable, Sendable {
    /// The index is on the phone and open.
    case available(BrandedFoodsIndex)
    /// The asset pack is downloading; `fractionCompleted` is `nil` until the system reports
    /// progress.
    case downloading(fractionCompleted: Double?)
    /// The asset pack isn't on the phone and isn't downloading, for example because the
    /// phone was offline. It's asked for again the next time the app comes to the front.
    case notDownloaded

    /// The open index, when there is one.
    public var index: BrandedFoodsIndex? {
        if case .available(let index) = self { index } else { nil }
    }
}

/// A status update the system reports for the asset pack, including background refreshes.
public enum BrandedFoodsPackUpdate: Equatable, Sendable {
    case downloading(fractionCompleted: Double?)
    case finished
    case failed
}

/// The edge between the app and the system's asset-pack manager (ADR 0001). The app
/// implements it with Background Assets; tests use a fake. Kept free of Background Assets
/// types so the Kit builds and tests on macOS.
@MainActor
public protocol BrandedFoodsPackSource: AnyObject {
    /// Where the index file is when the asset pack is on the phone, else `nil`. A refreshed
    /// pack can live at a different path, so this is asked again after every download.
    func localIndexURL() -> URL?
    /// Returns once the asset pack is on the phone, downloading it if needed.
    func download() async throws
    /// Asks the system to fetch a newer version of the asset pack, if there is one. The
    /// download is reported through `updates()`.
    func checkForUpdates() async throws
    /// Status updates for the asset pack, for as long as the app runs.
    func updates() -> AsyncStream<BrandedFoodsPackUpdate>
}

/// The branded foods index as delivered by its asset pack: opens it when it's on the phone,
/// says when it's still downloading, and switches to a refreshed pack once that finishes.
/// Searches made before then simply skip Branded foods.
@MainActor
@Observable
public final class BrandedFoodsPack {
    public private(set) var state: BrandedFoodsState

    @ObservationIgnored private let source: any BrandedFoodsPackSource
    @ObservationIgnored private var isRefreshing = false

    /// Opens the index if the pack is already on the phone. Until it is, the state is
    /// `.downloading`: the system starts fetching the pack when the app is installed.
    public init(source: any BrandedFoodsPackSource) {
        self.source = source
        state = .downloading(fractionCompleted: nil)
        if source.localIndexURL() != nil {
            state = openLocalIndex().map { .available($0) } ?? .notDownloaded
        }
    }

    /// Asks for the pack if it isn't on the phone, or for a newer version if it is. Call it
    /// when the app comes to the front; a call while one is running does nothing.
    public func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        if state.index != nil {
            do {
                try await source.checkForUpdates()
            } catch {
                Logger.brandedFoodsPack.error("Can't check for a newer branded foods index: \(error)")
            }
            return
        }
        if state == .notDownloaded {
            state = .downloading(fractionCompleted: nil)
        }
        do {
            try await source.download()
            apply(.finished)
        } catch {
            Logger.brandedFoodsPack.error("The branded foods index didn't download: \(error)")
            apply(.failed)
        }
    }

    /// Follows the system's status updates until the task is cancelled.
    public func followUpdates() async {
        for await update in source.updates() {
            apply(update)
        }
    }

    /// Takes in one status update. While a newer version downloads or fails, the index on
    /// the phone is still searched; a finished download reopens the index from wherever the
    /// pack now is.
    public func apply(_ update: BrandedFoodsPackUpdate) {
        switch update {
        case .downloading(let fractionCompleted):
            if state.index == nil {
                state = .downloading(fractionCompleted: fractionCompleted)
            }
        case .failed:
            if state.index == nil {
                state = .notDownloaded
            }
        case .finished:
            if let index = openLocalIndex() {
                state = .available(index)
            } else if state.index == nil {
                state = .notDownloaded
            }
        }
    }

    private func openLocalIndex() -> BrandedFoodsIndex? {
        guard let url = source.localIndexURL() else { return nil }
        do {
            return try BrandedFoodsIndex.open(at: url)
        } catch {
            // A file the app can't read is treated as missing; the next update may fix it.
            Logger.brandedFoodsPack.error("Can't open the branded foods index at \(url.path, privacy: .public): \(error)")
            return nil
        }
    }
}

extension Logger {
    static let brandedFoodsPack = Logger(subsystem: "com.xchrisbailey.MacroMajor", category: "BrandedFoodsPack")
}
