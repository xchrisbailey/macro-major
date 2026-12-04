import FoodDatabaseBuilder
import Foundation
import MacroMajorKit
import Testing

struct BrandedFoodsBuilderTests {
    let index: BrandedFoodsIndex

    init() throws {
        index = try BrandedFoodsFixture.build()
    }

    private func food(_ barcode: String) async throws -> Food? {
        try await index.food(for: #require(Barcode(barcode)))?.food
    }

    @Test func aBarcodeKeepsOnlyItsNewestRecord() async throws {
        // The 2021 and 2025 records share a barcode, written as GTIN-14 and as UPC-A.
        let yogurt = try #require(await food("00818290010001"))

        #expect(yogurt.reference == .branded("0818290010001"))
        #expect(yogurt.nutritionPer100Grams.macros.calories == 90)
        #expect(try await food("818290010001") == yogurt)
        #expect(try await index.food(for: .branded("0818290010001")) == yogurt)
    }

    @Test func discontinuedProductsAreDropped() async throws {
        let search = try FoodSearch(logbook: .fixture(now: "2026-12-01T12:00:00-05:00"), genericFoods: nil, brandedFoods: index)

        #expect(try await food("044000000013") == nil)
        #expect(try await search.results(for: "chocolate chip").brandedFoods.isEmpty)
    }

    @Test func packageSizesOfOneProductCollapseIntoOneFood() async throws {
        let search = try FoodSearch(logbook: .fixture(now: "2026-12-01T12:00:00-05:00"), genericFoods: nil, brandedFoods: index)

        // The 16 oz and 40 oz jars: same name, brand and nutrients, two barcodes.
        let small = try #require(await food("051500255162"))
        let large = try #require(await food("051500255407"))

        #expect(small == large)
        #expect(large.reference == .branded("0051500255407"))
        #expect(try await search.results(for: "peanut butter").brandedFoods.map(\.name) == [
            "Peanut Butter, Creamy (Skippy)",
            "Jif Creamy Peanut Butter",
        ])
    }

    @Test func namesAreInNormalCaseWithTheirBrand() async throws {
        let names = try await [
            "0818290010001", "0051500255407", "0073296024534", "0036800401234",
            "0812345670019", "0021908501239", "0040822011006",
        ].asyncMap { try await food($0)?.name }

        #expect(names == [
            "Greek Yogurt, Vanilla (Chobani)",
            // The brand is already in the name; the package size is not part of it.
            "Jif Creamy Peanut Butter",
            // A leading brand and a trailing repeat of the flavour are dropped.
            "Cider Vinegar (Key Food)",
            "Saltine Crackers (Full Circle Market)",
            // No brand name, so the owner without its company suffix.
            "Mango Chunks (Mobile International)",
            // Names already in mixed case keep it.
            "Larabar Cashew Cookie Fruit & Nut Bar",
            "Hummus, Classic (Sabra)",
        ])
    }

    @Test func thePackageServingIsAMeasure() async throws {
        let yogurt = try #require(await index.food(for: Barcode("0818290010001")!))
        let serving = Measure(name: "serving, 1 container", grams: 150)

        #expect(yogurt.serving == serving)
        #expect(yogurt.food.measures == [serving])
        #expect(try await food("0051500255407")?.measures == [Measure(name: "serving, 2 Tbsp", grams: 32)])
        // Label units spelled out, the weight already shown beside the Measure left off.
        #expect(try await food("0077890000013")?.measures == [Measure(name: "serving, 1 oz", grams: 30)])
        #expect(try await food("0021908501239")?.measures == [Measure(name: "serving, 1 bar", grams: 48)])
        // USDA stores weights as 32-bit floats: 0.6 arrives as 0.60000002384.
        #expect(try await food("0046000000018")?.measures == [Measure(name: "serving, 1/4 tsp", grams: 0.6)])
        // Drinks and liquids are labelled per 100 ml; a millilitre counts as a gram.
        #expect(try await food("0044100000014")?.measures == [Measure(name: "serving, 0.5 cup", grams: 120)])
    }

    @Test func dropsRecordsWithoutPlausibleMacrosOrAUsableBarcode() async throws {
        let output = BrandedFoodsFixture.temporaryURL()
        let report = try BrandedFoodsBuilder(release: BrandedFoodsFixture.release).build(to: output)

        #expect(try await food("0012000000019") == nil)  // no protein, carbs or fat
        #expect(try await food("0070000000017") == nil)  // 400 g of fat in 100 g
        #expect(report == BrandedFoodsBuildReport(
            foods: 12,
            barcodes: 13,
            droppedOlderRecords: 1,
            droppedDiscontinued: 1,
            droppedIncomplete: 2,
            droppedInvalidBarcodes: 1,
            collapsedPackageSizes: 1
        ))
    }

    @Test func prefixSearchFindsBrandedFoodsAsTheUserTypes() async throws {
        let search = try FoodSearch(logbook: .fixture(now: "2026-12-01T12:00:00-05:00"), genericFoods: nil, brandedFoods: index)

        // Too short to narrow 400,000 products; Branded foods wait for a third letter.
        #expect(try await search.results(for: "eg").brandedFoods.isEmpty)
        // Whole words first: "egg" is all of "Egg Whites" but only the start of "Eggnog".
        #expect(try await search.results(for: "egg").brandedFoods.map(\.name) == ["Egg Whites (All Whites)", "Eggnog (Hood)"])
        #expect(try await search.results(for: "eggn").brandedFoods.map(\.name) == ["Eggnog (Hood)"])
        // Brands are searchable too.
        #expect(try await search.results(for: "sabra hum").brandedFoods.map(\.name) == ["Hummus, Classic (Sabra)"])
    }

    @Test func refusesAReleaseMissingAFile() throws {
        let broken = FileManager.default.temporaryDirectory.appending(path: "usda-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: broken, withIntermediateDirectories: true)
        for file in ["food.csv", "food_nutrient.csv"] {
            try FileManager.default.copyItem(
                at: BrandedFoodsFixture.release.appending(path: file),
                to: broken.appending(path: file)
            )
        }

        #expect(throws: FoodDatabaseBuilderError.missingFile(broken.appending(path: "branded_food.csv"))) {
            try BrandedFoodsBuilder(release: broken).build(to: BrandedFoodsFixture.temporaryURL())
        }
    }
}

extension Sequence {
    func asyncMap<T>(_ transform: (Element) async throws -> T) async rethrows -> [T] {
        var results: [T] = []
        for element in self {
            try await results.append(transform(element))
        }
        return results
    }
}
