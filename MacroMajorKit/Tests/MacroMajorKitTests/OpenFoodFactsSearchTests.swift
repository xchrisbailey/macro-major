import Foundation
import MacroMajorKit
import Testing

/// "Search more": a name search on Open Food Facts that runs only when the user asks.
struct OpenFoodFactsSearchTests {
    let clock = TestClock("2026-12-01T12:00:00-05:00")
    let logbook: Logbook

    init() throws {
        logbook = try .fixture(clock: clock)
    }

    @Test func aSearchSendsOnlyWhatWasTypedAndAsksForProductsWithCalories() async throws {
        let server = FakeOpenFoodFacts([.status(200, body: OpenFoodFactsResponses.emptySearch)], clock: clock)

        _ = try await server.client().products(matching: "  Greek yogurt ")

        let request = try #require(server.requests.first)
        #expect(server.requests.count == 1)
        #expect(request.httpMethod == "GET")
        #expect(request.httpBody == nil)
        #expect(request.value(forHTTPHeaderField: "User-Agent") == "MacroMajor/1.2 (support@example.com)")
        #expect(request.value(forHTTPHeaderField: "Cookie") == nil)
        let url = try #require(request.url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) })
        #expect(url.scheme == "https")
        #expect(url.host == "search.openfoodfacts.org")
        #expect(url.path == "/search")
        let query = Dictionary(uniqueKeysWithValues: (url.queryItems ?? []).map { ($0.name, $0.value ?? "") })
        #expect(query == [
            "q": "greek yogurt nutriments.energy-kcal_100g:>0",
            "langs": "en",
            "boost_phrase": "true",
            "page_size": "20",
            "fields": "code,product_name,product_name_en,brands,serving_size,serving_quantity,serving_quantity_unit,nutriments,product_quantity,product_quantity_unit",
        ])
    }

    @Test func resultsComeBackAsLoggableProductsInOpenFoodFactsOrder() async throws {
        let server = FakeOpenFoodFacts([.status(200, body: OpenFoodFactsResponses.greekYogurtSearch)], clock: clock)

        let foods = try await server.client().products(matching: "greek yogurt")

        // The 20-digit code can't be kept by barcode and Jogurtas has no calories.
        #expect(foods.map(\.name) == ["Greek Yogurt (Dannon)", "Greek Yogurt (Chobani)"])
        let dannon = try #require(foods.first)
        #expect(dannon.reference == FoodReference(source: .openFoodFacts, identifier: "0036632078896"))
        #expect(dannon.nutritionPer100Grams.macros.calories.isClose(to: 74.9))
        #expect(dannon.nutritionPer100Grams.macros.protein.isClose(to: 4.89))
        #expect(dannon.nutritionPer100Grams.sodium?.isClose(to: 0.022) == true)
        // A single-serve cup: the package is the serving, so it's offered once.
        #expect(dannon.measures == [Measure(name: "serving", grams: 150)])
        #expect(foods.last?.measures == [Measure(name: "serving", grams: 153), Measure(name: "package", grams: 907)])
    }

    @Test func aProductIsCountedInItsLabelServingWhenItHasOne() async throws {
        let server = FakeOpenFoodFacts([.status(200, body: OpenFoodFactsResponses.greekYogurtSearch)], clock: clock)
        let foods = try await server.client().products(matching: "greek yogurt")
        let packageOnly = Food(
            reference: FoodReference(source: .openFoodFacts, identifier: "3017624010701"),
            name: "Nutella (Ferrero)",
            nutritionPer100Grams: Nutrition(macros: Macros(calories: 539, protein: 6.3, carbs: 57.5, fat: 30.9)),
            measures: [Measure(name: "package", grams: 400)]
        )

        #expect(foods.map(\.servingMeasure) == [Measure(name: "serving", grams: 150), Measure(name: "serving", grams: 153)])
        #expect(packageOnly.servingMeasure == nil)
    }

    @Test func nothingFoundIsAnEmptyListNotAnError() async throws {
        let server = FakeOpenFoodFacts([.status(200, body: OpenFoodFactsResponses.emptySearch)], clock: clock)

        #expect(try await server.client().products(matching: "grandma's lasagne").isEmpty)
    }

    @Test func searchSyntaxInTheTypedTextIsSearchedAsWords() async throws {
        let server = FakeOpenFoodFacts([.status(200, body: OpenFoodFactsResponses.emptySearch)], clock: clock)
        let client = server.client()

        _ = try await client.products(matching: "Ben & Jerry's: cookie-dough OR (brands:\"x\")")
        // Nothing left to search for, so nothing is sent.
        #expect(try await client.products(matching: " :*? ").isEmpty)

        #expect(server.requests.count == 1)
        let url = try #require(server.requests.first?.url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) })
        #expect(url.queryItems?.first { $0.name == "q" }?.value
            == "ben & jerry's cookie dough or brands x nutriments.energy-kcal_100g:>0")
    }

    // MARK: Keeping chosen products

    @Test func loggingAResultKeepsItOnThePhoneLikeAScannedProduct() async throws {
        let server = FakeOpenFoodFacts([.status(200, body: OpenFoodFactsResponses.greekYogurtSearch)], clock: clock)
        let client = server.client()
        let chobani = try #require(try await client.products(matching: "greek yogurt").last)
        let serving = Measure(name: "serving", grams: 153)

        let entry = try logbook.log(chobani, portion: .measure(serving, count: 1), to: .lunch, on: logbook.today)

        #expect(entry.nutrition.macros.calories.isClose(to: 117.81))
        let search = FoodSearch(logbook: logbook, genericFoods: nil)
        // History offers it with its package size, not just the serving it was logged in.
        #expect(try await search.results(for: "greek yogurt").history == [chobani])
        #expect(try await search.currentFood(for: entry) == chobani)
        // Scanning it later is answered from the phone.
        let lookup = BarcodeLookup(logbook: logbook, openFoodFacts: client)
        #expect(try await lookup.food(for: Barcode("9310653103609")!) == .found(chobani, serving: serving))
        #expect(server.requests.count == 1)
    }

    @Test func resultsThatAreOnlySeenAreNotKept() async throws {
        let server = FakeOpenFoodFacts([.status(200, body: OpenFoodFactsResponses.greekYogurtSearch)], clock: clock)
        let client = server.client()
        _ = try await client.products(matching: "greek yogurt")

        server.enqueue(.status(404, body: OpenFoodFactsResponses.notFound))
        let lookup = BarcodeLookup(logbook: logbook, openFoodFacts: client)
        #expect(try await lookup.food(for: Barcode("0036632078896")!) == .notFound(productName: nil))
        #expect(try await FoodSearch(logbook: logbook, genericFoods: nil).results(for: "greek yogurt").isEmpty)
    }

    @Test func aResultChosenForASavedMealIsKeptSoItsLogEntriesFindIt() async throws {
        let server = FakeOpenFoodFacts([.status(200, body: OpenFoodFactsResponses.greekYogurtSearch)], clock: clock)
        let dannon = try #require(try await server.client().products(matching: "greek yogurt").first)

        try logbook.keepOpenFoodFactsProduct(dannon)
        let savedMeal = try logbook.createSavedMeal(named: "Yogurt bowl", items: [.init(food: dannon, portion: .grams(150))])
        let entries = try logbook.log(savedMeal, to: .breakfast, on: logbook.today)

        let search = FoodSearch(logbook: logbook, genericFoods: nil)
        #expect(try await search.currentFood(for: try #require(entries.first)) == dannon)
    }

    @Test func aResultChosenInATextLogIsKeptWhenLogged() async throws {
        let server = FakeOpenFoodFacts([.status(200, body: OpenFoodFactsResponses.greekYogurtSearch)], clock: clock)
        let chobani = try #require(try await server.client().products(matching: "greek yogurt").last)
        var proposed = ProposedLogEntry(item: TextLogItem(name: "greek yogurt", quantity: 1), food: nil, meal: .breakfast)
        proposed.choose(chobani)

        try logbook.log([proposed], on: logbook.today)

        let search = FoodSearch(logbook: logbook, genericFoods: nil)
        #expect(try await search.results(for: "greek yogurt").history == [chobani])
    }

    // MARK: Backing off

    @Test func aRateLimitedSearchIsReportedAsSuchAndHoldsOffBarcodeLookupsToo() async throws {
        let server = FakeOpenFoodFacts([
            .status(429, body: ""), .status(429, body: ""), .status(429, body: ""),
        ], clock: clock)
        let client = server.client()
        let retryAt = clock.now.addingTimeInterval(60)

        await #expect(throws: OpenFoodFactsError.rateLimited(retryAt: retryAt)) {
            try await client.products(matching: "greek yogurt")
        }
        #expect(server.sleeps == [.seconds(1), .seconds(2)])
        #expect(server.requests.count == 3)

        // One backoff covers both kinds of request.
        await #expect(throws: OpenFoodFactsError.rateLimited(retryAt: retryAt)) {
            try await BarcodeLookup(logbook: logbook, openFoodFacts: client).food(for: Barcode("3017624010701")!)
        }
        #expect(server.requests.count == 3)
    }

    @Test func searchesStayWithinTenAMinuteWithoutBeingTold() async throws {
        let server = FakeOpenFoodFacts(clock: clock)
        let client = server.client()
        for second in 0..<10 {
            clock.set("2026-12-01T12:00:\(String(format: "%02d", second * 5))-05:00")
            server.enqueue(.status(200, body: OpenFoodFactsResponses.emptySearch))
            _ = try await client.products(matching: "greek yogurt")
        }

        // The eleventh within a minute of the first isn't sent.
        clock.set("2026-12-01T12:00:50-05:00")
        await #expect(throws: OpenFoodFactsError.rateLimited(retryAt: date("2026-12-01T12:01:00-05:00"))) {
            try await client.products(matching: "greek yogurt")
        }
        #expect(server.requests.count == 10)
        // Barcode lookups have their own, larger allowance.
        server.enqueue(.status(200, body: OpenFoodFactsResponses.nutella))
        _ = try await BarcodeLookup(logbook: logbook, openFoodFacts: client).food(for: Barcode("3017624010701")!)

        clock.set("2026-12-01T12:01:00-05:00")
        server.enqueue(.status(200, body: OpenFoodFactsResponses.emptySearch))
        _ = try await client.products(matching: "greek yogurt")
        #expect(server.requests.count == 12)
    }

    @Test func anOverloadedSearchServiceIsReportedUnavailable() async throws {
        let server = FakeOpenFoodFacts([.status(503, body: "", headers: ["Retry-After": "120"])], clock: clock)

        await #expect(throws: OpenFoodFactsError.unavailable(retryAt: clock.now.addingTimeInterval(120))) {
            try await server.client().products(matching: "greek yogurt")
        }
        #expect(server.requests.count == 1)
    }

    @Test func aRateLimitedBarcodeLookupHoldsOffSearchesToo() async throws {
        let server = FakeOpenFoodFacts([.status(429, body: "", headers: ["Retry-After": "30"])], clock: clock)
        let client = server.client()
        let retryAt = clock.now.addingTimeInterval(30)
        await #expect(throws: OpenFoodFactsError.rateLimited(retryAt: retryAt)) {
            try await BarcodeLookup(logbook: logbook, openFoodFacts: client).food(for: Barcode("3017624010701")!)
        }

        await #expect(throws: OpenFoodFactsError.rateLimited(retryAt: retryAt)) {
            try await client.products(matching: "greek yogurt")
        }

        clock.set("2026-12-01T12:00:31-05:00")
        server.enqueue(.status(200, body: OpenFoodFactsResponses.greekYogurtSearch))
        #expect(try await client.products(matching: "greek yogurt").count == 2)
        #expect(server.requests.count == 2)
    }
}
