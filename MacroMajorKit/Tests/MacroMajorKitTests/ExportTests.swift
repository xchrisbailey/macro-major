import Foundation
import MacroMajorKit
import Testing

struct ExportTests {
    static let logCredits =
        "\"Generic and branded food data: U.S. Department of Agriculture, Agricultural Research Service. FoodData Central. https://fdc.nal.usda.gov (public domain, CC0 1.0).\"\r\n"
        + "\"Contains information from Open Food Facts (https://openfoodfacts.org), which is made available here under the Open Database License (ODbL).\"\r\n"
    static let logHeader =
        "Day,Meal,Food name,Food source,Food ID,Portion,Grams,Calories (kcal),Protein (g),Carbs (g),Fat (g),"
        + "Fiber (g),Sugar (g),Saturated fat (g),Sodium (mg),Logged at\r\n"

    @Test func aGenericFoodRowCarriesItsFoodSourceUnderTheCreditsAndHeader() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T08:15:00-05:00")
        let banana = Food(
            reference: FoodReference(source: .generic, identifier: "1105314"),
            name: "Bananas, raw",
            nutritionPer100Grams: Nutrition(
                macros: Macros(calories: 89, protein: 1.09, carbs: 22.8, fat: 0.33),
                fiber: 2.6,
                sugar: 12.2,
                sodium: 1,
                saturatedFat: 0.112
            ),
            measures: [Measure(name: "cup, sliced", grams: 150)]
        )

        try logbook.log(banana, portion: .measure(Measure(name: "cup, sliced", grams: 150), count: 1.5), to: .breakfast, on: logbook.today)

        #expect(try logbook.logEntriesCSV() == Self.logCredits + Self.logHeader
            + "2026-12-01,Breakfast,\"Bananas, raw\",Generic food,1105314,\"1.5 cup, sliced\",225,200.25,2.45,51.3,0.74,"
            + "5.85,27.45,0.25,2.25,2026-12-01T08:15:00-05:00\r\n")
    }

    @Test(arguments: [
        (FoodSource.branded, "078742040127", "Branded food"),
        (.openFoodFacts, "3017624010701", "Open Food Facts product"),
        (.custom, "6f1c2a4e-3b0d-4c8e-9a51-2d7f0e8b4c13", "Custom food"),
        (.recipe, "0b6a8c1d-5e2f-4a37-8c90-1f4d3e2a5b6c", "Recipe"),
    ])
    func everyFoodSourceIsNamedInItsRow(source: FoodSource, identifier: String, title: String) throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T12:40:00-05:00")
        let food = Food(
            reference: FoodReference(source: source, identifier: identifier),
            name: "Toast",
            nutritionPer100Grams: Nutrition(macros: Macros(calories: 300, protein: 10, carbs: 50, fat: 5))
        )

        try logbook.log(food, portion: .ounces(2), to: .lunch, on: logbook.today)

        #expect(try logbook.logEntriesCSV() == Self.logCredits + Self.logHeader
            + "2026-12-01,Lunch,Toast,\(title),\(identifier),2 oz,56.7,170.1,5.67,28.35,2.83,,,,,2026-12-01T12:40:00-05:00\r\n")
    }

    @Test func aQuickAddRowHasNoFoodOrPortion() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T20:05:00-05:00")

        try logbook.quickAdd(Macros(calories: 650, protein: 40, carbs: 55, fat: 28), to: .dinner, on: logbook.today)

        #expect(try logbook.logEntriesCSV() == Self.logCredits + Self.logHeader
            + "2026-12-01,Dinner,,Quick add,,,,650,40,55,28,,,,,2026-12-01T20:05:00-05:00\r\n")
    }

    @Test func namesWithCommasQuotesAndLineBreaksAreQuoted() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T15:00:00-05:00")
        let chili = Food(
            reference: FoodReference(source: .custom, identifier: "6f1c2a4e-3b0d-4c8e-9a51-2d7f0e8b4c13"),
            name: "Mum's \"famous\" chili, extra hot",
            nutritionPer100Grams: Nutrition(macros: Macros(calories: 120, protein: 9, carbs: 8, fat: 6))
        )

        try logbook.log(chili, portion: .grams(250), to: .snacks, on: logbook.today)
        try logbook.quickAdd(Macros(calories: 300, protein: 4, carbs: 40, fat: 14), name: "Office cake\nsecond slice", to: .snacks, on: logbook.today)

        #expect(try logbook.logEntriesCSV() == Self.logCredits + Self.logHeader
            + "2026-12-01,Snacks,\"Mum's \"\"famous\"\" chili, extra hot\",Custom food,6f1c2a4e-3b0d-4c8e-9a51-2d7f0e8b4c13,"
            + "250 g,250,300,22.5,20,15,,,,,2026-12-01T15:00:00-05:00\r\n"
            + "2026-12-01,Snacks,\"Office cake\nsecond slice\",Quick add,,,,300,4,40,14,,,,,2026-12-01T15:00:00-05:00\r\n")
    }

    @Test func rowsRunOldestDayFirstThenInMealOrder() throws {
        let clock = TestClock("2026-12-02T21:00:00-05:00")
        let logbook = try Logbook.fixture(clock: clock)
        let yesterday = logbook.today.adding(days: -1, calendar: testCalendar)
        let macros = Macros(calories: 100, protein: 1, carbs: 1, fat: 1)

        try logbook.quickAdd(macros, name: "Late snack", to: .snacks, on: logbook.today)
        clock.set("2026-12-02T21:01:00-05:00")
        try logbook.quickAdd(macros, name: "Forgotten breakfast", to: .breakfast, on: logbook.today)
        clock.set("2026-12-02T21:02:00-05:00")
        try logbook.quickAdd(macros, name: "Yesterday's dinner", to: .dinner, on: yesterday)

        let rows = try logbook.logEntriesCSV().split(separator: "\r\n").dropFirst(3)
        #expect(rows.map { $0.split(separator: ",")[2] } == ["Yesterday's dinner", "Forgotten breakfast", "Late snack"])
    }

    @Test func weighInsExportInTimeOrderInKilogramsAndPounds() throws {
        let logbook = try Logbook.fixture(now: "2026-12-02T08:00:00-05:00")

        try logbook.logWeighIn(Measurement(value: 180, unit: .pounds), at: date("2026-12-02T07:10:00-05:00"))
        // 23:30 in New York is already the next day in UTC; the Day stays the user's.
        try logbook.logWeighIn(Measurement(value: 82.4, unit: .kilograms), at: date("2026-12-01T23:30:00-05:00"))

        #expect(try logbook.weighInsCSV() == "Day,Weighed at,Weight (kg),Weight (lb)\r\n"
            + "2026-12-01,2026-12-01T23:30:00-05:00,82.4,181.66\r\n"
            + "2026-12-02,2026-12-02T07:10:00-05:00,81.65,180\r\n")
    }
}

extension ExportTests {
    @Test func aQuickAddRowCarriesItsExtraNutrients() throws {
        let logbook = try Logbook.fixture(now: "2026-12-01T20:05:00-05:00")

        try logbook.quickAdd(
            Macros(calories: 650, protein: 40, carbs: 55, fat: 28),
            name: "Chili",
            to: .dinner,
            on: logbook.today,
            fiber: 9,
            sugar: 7,
            sodium: 610,
            saturatedFat: 4.5
        )

        #expect(try logbook.logEntriesCSV() == Self.logCredits + Self.logHeader
            + "2026-12-01,Dinner,Chili,Quick add,,,,650,40,55,28,9,7,4.5,610,2026-12-01T20:05:00-05:00\r\n")
    }
}

