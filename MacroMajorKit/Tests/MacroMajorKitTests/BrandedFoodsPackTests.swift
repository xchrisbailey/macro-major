import FoodDatabaseBuilder
import Foundation
import GRDB
import MacroMajorKit
import Testing

@MainActor
struct BrandedFoodsPackTests {
    let logbook: Logbook
    let genericFoods: GenericFoodsDatabase
    let source = FakeBrandedFoodsPackSource()

    init() throws {
        logbook = try .fixture(now: "2026-12-01T12:00:00-05:00")
        genericFoods = try GenericFoodsFixture.build()
    }

    private func search(_ pack: BrandedFoodsPack) -> FoodSearch {
        FoodSearch(logbook: logbook, genericFoods: genericFoods, brandedFoods: pack.state)
    }

    @Test func searchFindsBrandedFoodsWhenThePackIsAlreadyOnThePhone() async throws {
        source.installPack(at: try BrandedFoodsFixture.buildFile())

        let pack = BrandedFoodsPack(source: source)
        await pack.refresh()

        #expect(search(pack).isBrandedFoodsAvailable)
        #expect(try await search(pack).results(for: "humm").brandedFoods.map(\.name) == ["Hummus, Classic (Sabra)"])
    }

    @Test func searchSkipsBrandedFoodsAndSaysSoUntilThePackHasDownloaded() async throws {
        let pack = BrandedFoodsPack(source: source)

        #expect(pack.state == .unknown)
        #expect(!search(pack).isBrandedFoodsAvailable)
        #expect(try await search(pack).results(for: "humm").brandedFoods.isEmpty)
        #expect(try await search(pack).results(for: "humm").genericFoods.map(\.name) == ["Hummus, commercial"])

        await pack.apply(.downloading(fractionCompleted: 0.4))
        #expect(search(pack).brandedFoodsState == .downloading(fractionCompleted: 0.4))

        source.onDownload = { source in source.installPack(at: try BrandedFoodsFixture.buildFile()) }
        await pack.refresh()

        #expect(source.downloads == 1)
        #expect(try await search(pack).results(for: "humm").brandedFoods.map(\.name) == ["Hummus, Classic (Sabra)"])
    }

    @Test func theFirstRefreshOpensTheIndexAndInitDoesnt() async throws {
        source.installPack(at: try BrandedFoodsFixture.buildFile())

        let pack = BrandedFoodsPack(source: source)

        #expect(pack.state == .unknown)
        #expect(source.localIndexURLCalls == 0)

        await pack.refresh()

        #expect(source.localIndexURLCalls == 1)
        #expect(search(pack).isBrandedFoodsAvailable)
    }

    @Test func refreshJoinsAFinishedUpdateThatIsAlreadyOpeningThePack() async throws {
        source.installPack(at: try BrandedFoodsFixture.buildFile())
        let pack = BrandedFoodsPack(source: source)

        // Hold the finished update's open so the first refresh arrives while it's in flight.
        source.holdOpen()
        let finishing = Task { await pack.apply(.finished) }
        await source.waitUntilOpenStarts()
        let releasing = Task { source.releaseOpen() }
        await pack.refresh()
        await releasing.value
        await finishing.value

        #expect(source.localIndexURLCalls == 1)
        #expect(search(pack).isBrandedFoodsAvailable)
    }

    @Test func aFinishedUpdateDuringTheFirstOpenReopensTheNewPack() async throws {
        source.installPack(at: try BrandedFoodsFixture.buildFile(removingFoodsNamedLike: "Hummus%"))
        let pack = BrandedFoodsPack(source: source)

        // Hold the first open after it has copied the old pack, then let the update land.
        source.holdOpen()
        let refreshing = Task { await pack.refresh() }
        await source.waitUntilOpenStarts()
        source.installPack(at: try BrandedFoodsFixture.buildFile())

        let releasing = Task { source.releaseOpen() }
        await pack.apply(.finished)
        await releasing.value
        await refreshing.value

        #expect(source.localIndexURLCalls == 2)
        #expect(try await search(pack).results(for: "humm").brandedFoods.map(\.name) == ["Hummus, Classic (Sabra)"])
    }

    @Test func aFailedDownloadIsTriedAgainOnTheNextRefresh() async throws {
        let pack = BrandedFoodsPack(source: source)
        source.onDownload = { _ in throw URLError(.notConnectedToInternet) }

        await pack.refresh()

        #expect(pack.state == .notDownloaded)
        #expect(!search(pack).isBrandedFoodsAvailable)

        source.onDownload = { source in source.installPack(at: try BrandedFoodsFixture.buildFile()) }
        await pack.refresh()

        #expect(search(pack).isBrandedFoodsAvailable)
    }

    @Test func aRefreshedPackIsSearchedOnceItFinishes() async throws {
        source.installPack(at: try BrandedFoodsFixture.buildFile(removingFoodsNamedLike: "Hummus%"))
        let pack = BrandedFoodsPack(source: source)
        await pack.refresh()
        #expect(try await search(pack).results(for: "humm").brandedFoods.isEmpty)

        // While the newer version downloads, the one on the phone is still searched.
        await pack.apply(.downloading(fractionCompleted: 0.5))
        await pack.apply(.failed)
        #expect(search(pack).isBrandedFoodsAvailable)
        #expect(try await !search(pack).results(for: "greek").brandedFoods.isEmpty)

        source.installPack(at: try BrandedFoodsFixture.buildFile())
        await pack.apply(.finished)

        #expect(try await search(pack).results(for: "humm").brandedFoods.map(\.name) == ["Hummus, Classic (Sabra)"])
    }

    @Test func aRefreshDownloadsANewerPackAndSearchesIt() async throws {
        source.installPack(at: try BrandedFoodsFixture.buildFile(removingFoodsNamedLike: "Hummus%"))
        let pack = BrandedFoodsPack(source: source)
        await pack.refresh()
        source.onUpdate = { source in
            source.installPack(at: try BrandedFoodsFixture.buildFile())
            return true
        }

        await pack.refresh()

        #expect(source.downloads == 0)
        #expect(try await search(pack).results(for: "humm").brandedFoods.map(\.name) == ["Hummus, Classic (Sabra)"])
    }

    @Test func aRefreshWithoutANewerPackKeepsTheOpenIndex() async throws {
        source.installPack(at: try BrandedFoodsFixture.buildFile())
        let pack = BrandedFoodsPack(source: source)
        await pack.refresh()
        let opened = pack.state

        await pack.refresh()

        #expect(source.updateChecks == 2)
        #expect(pack.state == opened)
    }

    @Test func anIndexThatWontOpenLeavesSearchWithoutBrandedFoods() async throws {
        let unreadable = BrandedFoodsFixture.temporaryURL()
        try Data("not a database".utf8).write(to: unreadable)
        source.installPack(at: unreadable)
        // The download succeeds, so this covers a pack that arrives but won't open, rather
        // than a failed download.
        source.onDownload = { _ in }

        let pack = BrandedFoodsPack(source: source)
        await pack.refresh()

        #expect(pack.state == .notDownloaded)
        #expect(!search(pack).isBrandedFoodsAvailable)
    }
}

/// Stands in for the system's asset-pack manager: the test decides when the pack is on the
/// phone and what a download does.
@MainActor
final class FakeBrandedFoodsPackSource: BrandedFoodsPackSource {
    private var indexURL: URL?
    private(set) var downloads = 0
    private(set) var updateChecks = 0
    /// Every `localIndexURL()` call, so tests can pin that `init` opens nothing and that
    /// concurrent callers share one open.
    private(set) var localIndexURLCalls = 0
    /// Set by `holdOpen()`; the next `localIndexURL()` waits until `releaseOpen()`.
    private var isHoldingOpen = false
    private var openStarted: CheckedContinuation<Void, Never>?
    private var openRelease: CheckedContinuation<Void, Never>?
    /// What `download()` does; by default it fails as if offline.
    var onDownload: (FakeBrandedFoodsPackSource) async throws -> Void = { _ in throw URLError(.notConnectedToInternet) }
    /// What `downloadUpdate()` does; by default there's no newer pack.
    var onUpdate: (FakeBrandedFoodsPackSource) async throws -> Bool = { _ in false }

    func installPack(at url: URL) {
        indexURL = url
    }

    /// Holds the next open in `localIndexURL()` until `releaseOpen()`, so a test can start a
    /// second caller while the first open is in flight.
    func holdOpen() {
        isHoldingOpen = true
    }

    /// Returns once the held open has reached `localIndexURL()`.
    func waitUntilOpenStarts() async {
        await withCheckedContinuation { openStarted = $0 }
    }

    func releaseOpen() {
        openRelease?.resume()
        openRelease = nil
    }

    nonisolated func localIndexURL() async -> URL? {
        // The pack is read when the call starts: a test can replace it while the call is held
        // and this still answers with the pack that was copied.
        let url = await MainActor.run { () -> URL? in
            localIndexURLCalls += 1
            return indexURL
        }
        await holdOpenIfAsked()
        return url
    }

    private func holdOpenIfAsked() async {
        guard isHoldingOpen else { return }
        isHoldingOpen = false
        openStarted?.resume()
        openStarted = nil
        await withCheckedContinuation { openRelease = $0 }
    }

    func download() async throws {
        downloads += 1
        try await onDownload(self)
    }

    func downloadUpdate() async throws -> Bool {
        updateChecks += 1
        return try await onUpdate(self)
    }

    func updates() -> AsyncStream<BrandedFoodsPackUpdate> {
        AsyncStream { $0.finish() }
    }
}
