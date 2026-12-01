import Foundation

/// A Food the user typed in by hand, kept as entered: the label's values for one serving or
/// for 100 g, plus any Measures the user added.
public struct CustomFood: Identifiable, Hashable, Sendable {
    /// What the typed nutrition is for.
    public enum NutritionBasis: Hashable, Sendable {
        case per100Grams
        /// One of this Measure, such as a 60 g "bar". It's offered as the Food's first Measure.
        case serving(Measure)
    }

    public let id: UUID
    public var name: String
    public var basis: NutritionBasis
    /// The nutrition in one `basis`: 100 g, or one serving.
    public var nutrition: Nutrition
    /// Measures besides the serving, such as "slice".
    public var measures: [Measure]
    /// The barcode the Custom food was saved for, when made from an unknown scan. Saved in
    /// `Barcode`'s canonical form.
    public var barcode: String?

    public init(
        id: UUID = UUID(),
        name: String,
        basis: NutritionBasis,
        nutrition: Nutrition,
        measures: [Measure] = [],
        barcode: String? = nil
    ) {
        self.id = id
        self.name = name
        self.basis = basis
        self.nutrition = nutrition
        self.measures = measures
        self.barcode = barcode
    }

    public var reference: FoodReference {
        FoodReference(source: .custom, identifier: id.uuidString.lowercased())
    }

    /// The label's serving, when the user typed values for one.
    public var serving: Measure? {
        if case .serving(let serving) = basis { serving } else { nil }
    }

    /// The Custom food as something to search and log.
    public var food: Food {
        let basisGrams: Double
        var allMeasures = measures
        switch basis {
        case .per100Grams:
            basisGrams = 100
        case .serving(let serving):
            basisGrams = serving.grams
            allMeasures.insert(serving, at: 0)
        }
        return Food(
            reference: reference,
            name: name,
            nutritionPer100Grams: nutrition.scaled(by: 100 / basisGrams),
            measures: allMeasures
        )
    }
}

public enum CustomFoodError: Error, Hashable, Sendable {
    /// A Custom food needs a name.
    case blankName
    /// Calories, Macros and the extra nutrients must be finite numbers of zero or more.
    case invalidNutrition
    /// Every Measure, including the serving, needs a name and a weight above zero.
    case invalidMeasure
    /// No Custom food with that id, or it was deleted.
    case notFound
    /// A barcode must be an 8 to 14 digit retail code.
    case invalidBarcode
}

extension CustomFood {
    /// The Custom food with its name and Measure names trimmed, or the reason it can't be saved.
    func validated() throws -> CustomFood {
        var food = self
        food.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !food.name.isEmpty else { throw CustomFoodError.blankName }
        guard nutrition.isValidAmount else { throw CustomFoodError.invalidNutrition }
        food.measures = try measures.map { try $0.validated() }
        if case .serving(let serving) = basis {
            food.basis = .serving(try serving.validated())
        }
        if let barcode, !barcode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            guard let normalized = Barcode(barcode) else { throw CustomFoodError.invalidBarcode }
            food.barcode = normalized.digits
        } else {
            food.barcode = nil
        }
        return food
    }
}

private extension Measure {
    func validated() throws -> Measure {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, grams.isFinite, grams > 0 else { throw CustomFoodError.invalidMeasure }
        return Measure(name: trimmed, grams: grams)
    }
}

extension Nutrition {
    /// Every known value is a finite number of zero or more.
    var isValidAmount: Bool {
        macros.isValidAmount && [fiber, sugar, sodium, saturatedFat].allSatisfy { value in
            value.map { $0.isFinite && $0 >= 0 } ?? true
        }
    }
}
