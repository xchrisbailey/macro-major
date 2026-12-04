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

        #expect(pack.state == .downloading(fractionCompleted: nil))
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
    /// What `download()` does; by default it fails as if offline.
    var onDownload: (FakeBrandedFoodsPackSource) async throws -> Void = { _ in throw URLError(.notConnectedToInternet) }
    /// What `downloadUpdate()` does; by default there's no newer pack.
    var onUpdate: (FakeBrandedFoodsPackSource) async throws -> Bool = { _ in false }

    func installPack(at url: URL) {
        indexURL = url
    }

    nonisolated func localIndexURL() async -> URL? {
        await MainActor.run { indexURL }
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
