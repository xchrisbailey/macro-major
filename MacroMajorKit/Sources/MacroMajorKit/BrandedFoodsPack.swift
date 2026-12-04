import Foundation
import Observation
import os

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
        // Asked once: the app's source hands out a new copy of the file on every call.
        if let url = source.localIndexURL() {
            state = openIndex(at: url).map { .available($0) } ?? .notDownloaded
        }
    }

    /// Downloads the pack if it isn't on the phone, or a newer version if there is one, and
    /// opens what arrives. Call it when the app comes to the front; a call while one is
    /// running does nothing.
    public func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        if state.index != nil {
            do {
                if try await source.downloadUpdate() {
                    apply(.finished)
                }
            } catch {
                Logger.brandedFoodsPack.error("A newer branded foods index didn't download: \(error)")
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

    /// Follows the system's download progress, including downloads the system started on
    /// its own, until the task is cancelled or the system ends the updates.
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
        source.localIndexURL().flatMap(openIndex(at:))
    }

    private func openIndex(at url: URL) -> BrandedFoodsIndex? {
        do {
            return try BrandedFoodsIndex.open(at: url)
        } catch {
            // A file the app can't read is treated as missing; the next update may fix it.
            Logger.brandedFoodsPack.error("Can't open the branded foods index at \(url.path(percentEncoded: false), privacy: .public): \(error)")
            return nil
        }
    }
}

extension Logger {
    static let brandedFoodsPack = Logger(subsystem: "com.xchrisbailey.MacroMajor", category: "BrandedFoodsPack")
}
