import Foundation
import MacroMajorKit
import Testing

struct BarcodeTests {
    @Test func upcAEan13AndGtin14FormsOfOneCodeAreTheSameBarcode() throws {
        let upcA = try #require(Barcode("012345678905"))
        let ean13 = try #require(Barcode("0012345678905"))
        let gtin14 = try #require(Barcode(" 00012345678905 "))

        #expect(upcA == ean13)
        #expect(ean13 == gtin14)
        // The form Open Food Facts uses, so a cached product's code matches what was scanned.
        #expect(upcA.digits == "0012345678905")
        #expect(Barcode("96385074")?.digits == "96385074")
        #expect(Barcode("10012345678902")?.digits == "10012345678902")
    }

    @Test func textThatIsNotARetailBarcodeIsRejected() {
        #expect(Barcode("") == nil)
        #expect(Barcode("1234567") == nil)
        #expect(Barcode("123456789012345") == nil)
        #expect(Barcode("0012-3456-7890") == nil)
        #expect(Barcode("https://example.com") == nil)
        #expect(Barcode("00000000") == nil)
    }
}

struct BarcodeLookupTests {
    let clock = TestClock("2026-12-01T12:00:00-05:00")
    let logbook: Logbook

    init() throws {
        logbook = try .fixture(clock: clock)
    }

    private func lookup(_ server: FakeOpenFoodFacts) -> BarcodeLookup {
        BarcodeLookup(logbook: logbook, openFoodFacts: server.client())
    }

    private let nutella = Barcode("3017624010701")!

    // MARK: Open Food Facts

    @Test func anUnknownBarcodeAsksOpenFoodFactsForOnlyTheNeededFieldsAndNothingElse() async throws {
        let server = FakeOpenFoodFacts([.status(200, body: OpenFoodFactsResponses.nutella)], clock: clock)

        _ = try await lookup(server).food(for: nutella)

        let request = try #require(server.requests.first)
        #expect(server.requests.count == 1)
        #expect(request.httpMethod == "GET")
        #expect(request.httpBody == nil)
        #expect(request.value(forHTTPHeaderField: "User-Agent") == "MacroMajor/1.2 (support@example.com)")
        #expect(request.value(forHTTPHeaderField: "Cookie") == nil)
        let url = try #require(request.url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) })
        #expect(url.scheme == "https")
        #expect(url.host == "world.openfoodfacts.org")
        #expect(url.path == "/api/v3/product/3017624010701")
        #expect(url.queryItems == [URLQueryItem(
            name: "fields",
            value: "code,product_name,product_name_en,brands,serving_size,serving_quantity,serving_quantity_unit,nutriments,product_quantity,product_quantity_unit"
        )])
    }

    @Test func aFoundProductComesBackPer100GramsWithItsPackageAsAMeasure() async throws {
        let server = FakeOpenFoodFacts([.status(200, body: OpenFoodFactsResponses.nutella)], clock: clock)

        let result = try await lookup(server).food(for: nutella)

        guard case .found(let food, let serving) = result else {
            Issue.record("Expected Nutella to be found, got \(result)")
            return
        }
        #expect(food.reference == FoodReference(source: .openFoodFacts, identifier: "3017624010701"))
        #expect(food.name == "Nutella (Ferrero)")
        #expect(food.nutritionPer100Grams.macros.calories.isClose(to: 539))
        #expect(food.nutritionPer100Grams.macros.carbs.isClose(to: 57.5))
        #expect(food.nutritionPer100Grams.sodium?.isClose(to: 43) == true)
        #expect(food.nutritionPer100Grams.saturatedFat?.isClose(to: 10.6) == true)
        #expect(food.nutritionPer100Grams.fiber == nil)
        #expect(serving == nil)
        #expect(food.measures == [Measure(name: "package", grams: 400)])
    }

    @Test func aProductLabelledPerServingOffersItsServingFirst() async throws {
        let server = FakeOpenFoodFacts([.status(200, body: OpenFoodFactsResponses.yogurt)], clock: clock)

        let result = try await lookup(server).food(for: Barcode("894700010045")!)

        guard case .found(let food, let serving?) = result else {
            Issue.record("Expected the yogurt with a serving, got \(result)")
            return
        }
        #expect(food.name == "Plain Non-Fat Greek Yogurt (Chobani)")
        #expect(serving == Measure(name: "serving", grams: 150))
        // A single-serve pot: the package is the serving, so it isn't offered twice.
        #expect(food.measures == [serving])
        // Energy only in kJ: 276 kJ ÷ 4.184.
        #expect(food.nutritionPer100Grams.macros.calories.isClose(to: 65.97, within: 0.01))
        let perServing = food.nutrition(for: .measure(serving, count: 1))
        #expect(perServing.macros.protein.isClose(to: 15))
        #expect(perServing.macros.calories.isClose(to: 98.95, within: 0.01))
        // Salt 0.0925 g per 100 g is 37 mg sodium; 55.5 mg in a pot.
        #expect(perServing.sodium?.isClose(to: 55.5) == true)
    }

    @Test func aSecondScanOfTheSameProductIsAnsweredOfflineFromThePhone() async throws {
        let server = FakeOpenFoodFacts([.status(200, body: OpenFoodFactsResponses.yogurt)], clock: clock)
        let lookup = lookup(server)
        let first = try await lookup.food(for: Barcode("0894700010045")!)

        // The UPC-A form of the same code, with the network gone.
        let second = try await lookup.food(for: Barcode("894700010045")!)

        #expect(second == first)
        #expect(server.requests.count == 1)
    }

    @Test func aCachedProductStaysLoggableAndSearchable() async throws {
        let server = FakeOpenFoodFacts([.status(200, body: OpenFoodFactsResponses.nutella)], clock: clock)
        guard case .found(let food, _) = try await lookup(server).food(for: nutella) else {
            Issue.record("Expected Nutella to be found")
            return
        }
        let entry = try logbook.log(food, portion: .grams(15), to: .breakfast, on: logbook.today)

        let search = FoodSearch(logbook: logbook, genericFoods: nil)
        #expect(entry.nutrition.macros.calories.isClose(to: 80.85))
        #expect(try await search.currentFood(for: entry) == food)
        #expect(try await search.results(for: "nutella").history == [food])
    }

    @Test func aScannedProductIsSearchableBeforeItIsLogged() async throws {
        let server = FakeOpenFoodFacts([.status(200, body: OpenFoodFactsResponses.nutella)], clock: clock)
        guard case .found(let food, _) = try await lookup(server).food(for: nutella) else {
            Issue.record("Expected Nutella to be found")
            return
        }

        let results = try await FoodSearch(logbook: logbook, genericFoods: nil).results(for: "nutel")

        // Scanned and backed out of: kept on the phone with its Measures, so search finds it.
        #expect(results.history == [food])
    }

    @Test func aBarcodeOpenFoodFactsDoesNotKnowIsNotFoundAndNotCached() async throws {
        let server = FakeOpenFoodFacts([
            .status(404, body: OpenFoodFactsResponses.notFound),
            .status(404, body: OpenFoodFactsResponses.notFound),
        ], clock: clock)
        let lookup = lookup(server)

        #expect(try await lookup.food(for: Barcode("0012345678905")!) == .notFound(productName: nil))
        // It may be added to Open Food Facts later, so the next scan asks again.
        #expect(try await lookup.food(for: Barcode("0012345678905")!) == .notFound(productName: nil))
        #expect(server.requests.count == 2)
    }

    @Test func aProductWithoutNutritionIsNotFoundButKeepsItsName() async throws {
        let server = FakeOpenFoodFacts([.status(200, body: OpenFoodFactsResponses.noNutrition)], clock: clock)

        let result = try await lookup(server).food(for: Barcode("5000000000001")!)

        #expect(result == .notFound(productName: "Mystery bar"))
    }

    // MARK: Backing off

    @Test func aRateLimitedLookupWaitsAsToldAndTriesAgain() async throws {
        let server = FakeOpenFoodFacts([
            .status(429, body: "", headers: ["Retry-After": "2"]),
            .status(200, body: OpenFoodFactsResponses.nutella),
        ], clock: clock)

        let result = try await lookup(server).food(for: nutella)

        guard case .found = result else {
            Issue.record("Expected Nutella after the retry, got \(result)")
            return
        }
        #expect(server.sleeps == [.seconds(2)])
        #expect(server.requests.count == 2)
    }

    @Test func aLookupThatStaysRateLimitedGivesUpAndHoldsOffBeforeAskingAgain() async throws {
        let server = FakeOpenFoodFacts([
            .status(429, body: ""), .status(429, body: ""), .status(429, body: ""),
        ], clock: clock)
        let lookup = lookup(server)
        let retryAt = clock.now.addingTimeInterval(60)

        await #expect(throws: OpenFoodFactsError.rateLimited(retryAt: retryAt)) {
            try await lookup.food(for: nutella)
        }
        #expect(server.requests.count == 3)
        #expect(server.sleeps == [.seconds(1), .seconds(2)])

        // Still holding off: fails straight away without a request.
        await #expect(throws: OpenFoodFactsError.rateLimited(retryAt: retryAt)) {
            try await lookup.food(for: Barcode("0012345678905")!)
        }
        #expect(server.requests.count == 3)

        clock.set("2026-12-01T12:01:01-05:00")
        server.enqueue(.status(200, body: OpenFoodFactsResponses.nutella))
        guard case .found = try await lookup.food(for: nutella) else {
            Issue.record("Expected Nutella once the wait was over")
            return
        }
        #expect(server.requests.count == 4)
    }

    @Test func anOverloadedServerIsRetriedWithGrowingWaitsThenReportedUnavailable() async throws {
        let server = FakeOpenFoodFacts([
            .status(503, body: ""), .status(503, body: ""), .status(503, body: "", headers: ["Retry-After": "120"]),
        ], clock: clock)

        await #expect(throws: OpenFoodFactsError.unavailable(retryAt: clock.now.addingTimeInterval(120))) {
            try await lookup(server).food(for: nutella)
        }
        #expect(server.sleeps == [.seconds(1), .seconds(2)])
        #expect(server.requests.count == 3)
    }

    @Test func aLongRetryAfterIsNotWaitedOutInFrontOfTheUser() async throws {
        let server = FakeOpenFoodFacts([.status(503, body: "", headers: ["Retry-After": "300"])], clock: clock)

        await #expect(throws: OpenFoodFactsError.unavailable(retryAt: clock.now.addingTimeInterval(300))) {
            try await lookup(server).food(for: nutella)
        }
        #expect(server.sleeps.isEmpty)
        #expect(server.requests.count == 1)
    }

    @Test func noConnectionIsReportedAsSuch() async throws {
        let server = FakeOpenFoodFacts([.offline], clock: clock)

        await #expect(throws: URLError(.notConnectedToInternet)) {
            try await lookup(server).food(for: nutella)
        }
    }

    // MARK: Custom foods

    @Test func aNotFoundBarcodeSavedAsACustomFoodIsFoundByTheNextScanWithoutAsking() async throws {
        let server = FakeOpenFoodFacts([.status(404, body: OpenFoodFactsResponses.notFound)], clock: clock)
        let lookup = lookup(server)
        let scanned = Barcode("0012345678905")!
        #expect(try await lookup.food(for: scanned) == .notFound(productName: nil))

        let serving = Measure(name: "bar", grams: 60)
        let saved = try logbook.createCustomFood(CustomFood(
            name: "Corner shop flapjack",
            basis: .serving(serving),
            nutrition: Nutrition(macros: Macros(calories: 260, protein: 4, carbs: 34, fat: 12)),
            barcode: scanned.digits
        ))

        // Scanned again, this time read as UPC-A.
        let result = try await lookup.food(for: Barcode("012345678905")!)
        #expect(result == .found(saved.food, serving: serving))
        #expect(server.requests.count == 1)
    }

    @Test func aCustomFoodWinsOverACachedProductWithTheSameBarcode() async throws {
        let server = FakeOpenFoodFacts([.status(200, body: OpenFoodFactsResponses.nutella)], clock: clock)
        let lookup = lookup(server)
        _ = try await lookup.food(for: nutella)
        let mine = try logbook.createCustomFood(CustomFood(
            name: "Nutella, my label",
            basis: .per100Grams,
            nutrition: Nutrition(macros: Macros(calories: 530, protein: 6, carbs: 58, fat: 31)),
            barcode: "3017624010701"
        ))

        #expect(try await lookup.food(for: nutella) == .found(mine.food, serving: nil))

        try logbook.deleteCustomFood(id: mine.id)
        guard case .found(let food, _) = try await lookup.food(for: nutella) else {
            Issue.record("Expected the cached product once the Custom food was deleted")
            return
        }
        #expect(food.source == .openFoodFacts)
        #expect(server.requests.count == 1)
    }

    // MARK: Branded foods index

    @Test func theBrandedFoodsIndexAnswersFirstAndOffline() async throws {
        let server = FakeOpenFoodFacts([], clock: clock)
        let branded = try BrandedFoodsFixture.build()
        // Even a Custom food with the same barcode comes after the index.
        try logbook.createCustomFood(CustomFood(
            name: "My vanilla yogurt",
            basis: .per100Grams,
            nutrition: Nutrition(macros: Macros(calories: 95, protein: 8, carbs: 12, fat: 0)),
            barcode: "0818290010001"
        ))

        let result = try await BarcodeLookup(logbook: logbook, brandedFoods: branded, openFoodFacts: server.client())
            .food(for: Barcode("818290010001")!)

        guard case .found(let food, let serving) = result else {
            Issue.record("Expected the Branded food, got \(result)")
            return
        }
        #expect(serving == Measure(name: "serving, 1 container", grams: 150))
        #expect(food.reference == .branded("0818290010001"))
        #expect(food.name == "Greek Yogurt, Vanilla (Chobani)")
        #expect(server.requests.isEmpty)
    }

    @Test func aBarcodeTheIndexDoesNotHaveFallsBackToCustomFoodsThenOpenFoodFacts() async throws {
        let server = FakeOpenFoodFacts([.status(200, body: OpenFoodFactsResponses.nutella)], clock: clock)
        let lookup = try BarcodeLookup(logbook: logbook, brandedFoods: BrandedFoodsFixture.build(), openFoodFacts: server.client())
        let flapjack = try logbook.createCustomFood(CustomFood(
            name: "Flapjack",
            basis: .per100Grams,
            nutrition: Nutrition(macros: Macros(calories: 430, protein: 6, carbs: 55, fat: 20)),
            barcode: "0012345678905"
        ))

        #expect(try await lookup.food(for: Barcode("0012345678905")!) == .found(flapjack.food, serving: nil))
        guard case .found(let product, _) = try await lookup.food(for: nutella) else {
            Issue.record("Expected Nutella from Open Food Facts")
            return
        }
        #expect(product.source == .openFoodFacts)
        #expect(server.requests.count == 1)
    }

    @Test func aCustomFoodKeepsItsBarcodeInOneFormWhateverWasTyped() throws {
        let saved = try logbook.createCustomFood(CustomFood(
            name: "Flapjack",
            basis: .per100Grams,
            nutrition: Nutrition(macros: Macros(calories: 430, protein: 6, carbs: 55, fat: 20)),
            barcode: "012345678905"
        ))

        #expect(saved.barcode == "0012345678905")
        #expect(throws: CustomFoodError.invalidBarcode) {
            try logbook.createCustomFood(CustomFood(
                name: "Flapjack",
                basis: .per100Grams,
                nutrition: Nutrition(macros: Macros(calories: 430, protein: 6, carbs: 55, fat: 20)),
                barcode: "not a barcode"
            ))
        }
    }
}

private extension Double {
    func isClose(to other: Double, within tolerance: Double) -> Bool {
        abs(self - other) < tolerance
    }
}
