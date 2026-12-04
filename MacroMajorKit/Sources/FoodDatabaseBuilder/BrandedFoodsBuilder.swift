import Foundation
import GRDB
import MacroMajorKit

/// Builds the branded foods index from an unzipped USDA FoodData Central Branded Foods CSV
/// release: one Food per product, found by name, brand or any of its barcodes.
public struct BrandedFoodsBuilder {
    static let requiredFiles = ["food.csv", "branded_food.csv", "food_nutrient.csv"]

    let release: URL

    public init(release: URL) {
        self.release = release
    }

    /// Writes the index to `output`, replacing any file there.
    @discardableResult
    public func build(to output: URL) throws -> BrandedFoodsBuildReport {
        // Check every input up front so a broken release fails before minutes of reading.
        for file in Self.requiredFiles {
            let url = release.appending(path: file)
            guard FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else {
                throw FoodDatabaseBuilderError.missingFile(url)
            }
        }
        var report = BrandedFoodsBuildReport(
            foods: 0, barcodes: 0, droppedOlderRecords: 0, droppedDiscontinued: 0,
            droppedIncomplete: 0, droppedInvalidBarcodes: 0, collapsedPackageSizes: 0
        )

        let newest = try newestRecordPerBarcode(report: &report)
        let current = newest.values.filter { !$0.isDiscontinued }
        report.droppedDiscontinued = newest.count - current.count
        let amounts = try nutrientAmounts(for: Set(current.map(\.id)))

        // One Food per product: package sizes share name, brand and nutrients but not barcodes.
        var products: [ProductKey: BrandedProduct] = [:]
        for record in current {
            guard let nutrition = amounts[record.id]?.nutrition else {
                report.droppedIncomplete += 1
                continue
            }
            let brand = BrandedFoodText.brand(name: record.brandName, owner: record.brandOwner)
            let product = BrandedFoodText.productName(record.description, brand: brand)
            let key = ProductKey(
                product: SearchText(product).normalized,
                brand: SearchText(brand ?? "").normalized,
                nutrition: nutrition
            )
            let candidate = BrandedProduct(
                record: record,
                name: BrandedFoodText.displayName(product: product, brand: brand),
                nutrition: nutrition,
                serving: record.serving,
                barcodes: [record.barcode]
            )
            if var existing = products[key] {
                report.collapsedPackageSizes += 1
                existing.absorb(candidate)
                products[key] = existing
            } else {
                products[key] = candidate
            }
        }

        let foods = products.values.sorted { $0.record.id < $1.record.id }
        try? FileManager.default.removeItem(at: output)
        let writer = try DatabaseQueue(path: output.path(percentEncoded: false))
        try writer.write { db in
            try BrandedFoodsSchema.create(in: db)
            try db.execute(
                sql: "INSERT INTO metadata (key, value) VALUES ('brandedRelease', ?)",
                arguments: [release.lastPathComponent]
            )
            let insertBarcode = try db.makeStatement(
                sql: "INSERT INTO \(BrandedFoodsSchema.barcodeTable) (code, foodId) VALUES (?, ?)"
            )
            for food in foods {
                try BrandedFoodRow(
                    id: food.record.id,
                    barcode: food.record.barcode,
                    name: food.name,
                    nutritionPer100Grams: food.nutrition,
                    serving: food.serving
                ).insert(db)
                for barcode in food.barcodes.sorted(by: { $0.digits < $1.digits }) {
                    try insertBarcode.execute(arguments: [barcode.digits, food.record.id])
                }
            }
            try BrandedFoodsSchema.createSearchIndex(in: db)
        }
        // Rollback journal, not WAL, and compacted: the app opens this read-only.
        try writer.vacuum()
        try writer.close()

        report.foods = foods.count
        report.barcodes = foods.reduce(0) { $0 + $1.barcodes.count }
        return report
    }

    /// The newest record for each barcode. USDA adds a new record (with a new FDC id) each
    /// time a product's label changes, and the latest publication is the current one.
    private func newestRecordPerBarcode(report: inout BrandedFoodsBuildReport) throws -> [Barcode: BrandedRecord] {
        var foods: [Int64: (description: String, publicationDate: String)] = [:]
        try CSVReader.read(file("food.csv"), requiring: ["fdc_id", "data_type", "description", "publication_date"]) { row in
            guard row["data_type"] == "branded_food", let id = Int64(row["fdc_id"]) else { return }
            let description = row["description"].trimmingCharacters(in: .whitespaces)
            guard !description.isEmpty else { return }
            foods[id] = (description, row["publication_date"])
        }

        var newest: [Barcode: BrandedRecord] = [:]
        try CSVReader.read(file("branded_food.csv"), requiring: [
            "fdc_id", "brand_owner", "brand_name", "gtin_upc", "serving_size", "serving_size_unit",
            "household_serving_fulltext", "discontinued_date",
        ]) { row in
            guard let id = Int64(row["fdc_id"]), let food = foods[id] else { return }
            guard let barcode = Barcode(row["gtin_upc"]) else {
                report.droppedInvalidBarcodes += 1
                return
            }
            let record = BrandedRecord(
                id: id,
                barcode: barcode,
                publicationDate: food.publicationDate,
                description: food.description,
                brandName: row["brand_name"],
                brandOwner: row["brand_owner"],
                serving: BrandedFoodText.serving(
                    size: row["serving_size"], unit: row["serving_size_unit"], household: row["household_serving_fulltext"]
                ),
                isDiscontinued: !row["discontinued_date"].trimmingCharacters(in: .whitespaces).isEmpty
            )
            if let other = newest[barcode] {
                report.droppedOlderRecords += 1
                guard record.isNewer(than: other) else { return }
            }
            newest[barcode] = record
        }
        return newest
    }

    private func nutrientAmounts(for ids: Set<Int64>) throws -> [Int64: NutrientAmounts] {
        var amounts: [Int64: NutrientAmounts] = [:]
        try CSVReader.read(file("food_nutrient.csv"), requiring: ["fdc_id", "nutrient_id", "amount"]) { row in
            guard let nutrient = NutrientAmounts.Nutrient(rawValue: row["nutrient_id"]),
                  let id = Int64(row["fdc_id"]), ids.contains(id),
                  let amount = Double(row["amount"]), amount.isFinite, amount >= 0
            else { return }
            amounts[id, default: NutrientAmounts()][nutrient] = amount
        }
        return amounts
    }

    private func file(_ name: String) -> URL {
        release.appending(path: name)
    }
}
