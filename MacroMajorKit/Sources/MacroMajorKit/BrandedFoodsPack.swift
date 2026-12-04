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
    /// The open in flight and the pack generation it started from, so an open that began
    /// before a finished update isn't reused for the new pack.
    @ObservationIgnored private var opening: (generation: Int, task: Task<BrandedFoodsIndex?, Never>)?
    /// Bumped when a pack finishes downloading; an open from before then may have copied the
    /// pack that was replaced.
    @ObservationIgnored private var generation = 0

    /// Until the index is opened (by `refresh()` or a finished update), the state is
    /// `.unknown`: the app hasn't looked for the pack yet, so search doesn't claim a
    /// download is under way.
    public init(source: any BrandedFoodsPackSource) {
        self.source = source
        state = .unknown
    }

    /// Downloads the pack if it isn't on the phone, or a newer version if there is one, and
    /// opens what arrives. Call it when the app comes to the front; a call while one is
    /// running does nothing.
    public func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        if state.index == nil, let index = await openIndexFromSource() {
            state = .available(index)
        }
        if state.index != nil {
            do {
                if try await source.downloadUpdate() {
                    await apply(.finished)
                }
            } catch {
                Logger.brandedFoodsPack.error("A newer branded foods index didn't download: \(error)")
            }
            return
        }
        if state == .notDownloaded || state == .unknown {
            state = .downloading(fractionCompleted: nil)
        }
        do {
            try await source.download()
            await apply(.finished)
        } catch {
            Logger.brandedFoodsPack.error("The branded foods index didn't download: \(error)")
            await apply(.failed)
        }
    }

    /// Follows the system's download progress, including downloads the system started on
    /// its own, until the task is cancelled or the system ends the updates.
    public func followUpdates() async {
        for await update in source.updates() {
            await apply(update)
        }
    }

    /// Takes in one status update. While a newer version downloads or fails, the index on
    /// the phone is still searched; a finished download reopens the index from wherever the
    /// pack now is.
    public func apply(_ update: BrandedFoodsPackUpdate) async {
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
            // The pack may have changed under an open that's already running.
            generation += 1
            if let index = await openIndexFromSource() {
                state = .available(index)
            } else if state.index == nil {
                state = .notDownloaded
            }
        }
    }

    /// The source clones the index out of the pack off the main actor; opening it and putting
    /// it in the state happen back here. Callers that arrive while an open for the same pack
    /// is running wait for it rather than copying and opening the pack again.
    private func openIndexFromSource() async -> BrandedFoodsIndex? {
        while true {
            let openGeneration = generation
            if let opening {
                if opening.generation != openGeneration {
                    // An open from before a finished update may have copied the old pack. Let
                    // it finish so copies don't overlap, then open the pack that arrived.
                    _ = await opening.task.value
                    if self.opening?.generation == opening.generation {
                        self.opening = nil
                    }
                    continue
                }
                let index = await opening.task.value
                if generation == openGeneration {
                    return index
                }
                // A pack finished while waiting; open it rather than reuse the old index.
                continue
            }
            let task = Task<BrandedFoodsIndex?, Never> {
                guard let url = await source.localIndexURL() else { return nil }
                return openIndex(at: url)
            }
            opening = (openGeneration, task)
            let index = await task.value
            if self.opening?.generation == openGeneration {
                self.opening = nil
            }
            if generation == openGeneration {
                return index
            }
        }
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
