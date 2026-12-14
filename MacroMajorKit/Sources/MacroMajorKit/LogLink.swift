import Foundation

/// A `macromajor://log` **Log link**: a meal another app or shortcut asks Macro Major to
/// offer for logging, with its nutrition per serving.
///
/// The link only ever pre-fills a confirmation sheet; nothing is logged until the user adds it.
public struct LogLink: Hashable, Sendable {
    /// What the meal is called; `nil` when the link gave no usable name.
    public let name: String?
    /// The nutrition of one serving, as the link gave it.
    public let nutrition: Nutrition
    /// How many servings the sender suggests; always above zero.
    public let servings: Double
    /// The Meal the sender suggests, if any; otherwise the sheet suggests one.
    public let meal: Meal?
    /// The Day the sender suggests, if any; otherwise the sheet starts on today.
    public let day: Day?
    /// The app that sent the link, for a note in the sheet.
    public let source: String?
    /// Whether the sender's numbers are an estimate rather than measured.
    public let estimated: Bool
    /// The nutrients the link actually carried, so the sheet can point out the ones it left out.
    public let givenNutrients: Set<Nutrient>

    /// The entry name the sheet starts with: the name with the serving count when it isn't
    /// one serving, so the log says how much was eaten without a schema change (ADR 0005).
    public var defaultEntryName: String? { entryName(for: servings) }

    public init(url: URL, calendar: Calendar = .autoupdatingCurrent) throws(LogLinkError) {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.scheme?.lowercased() == Self.scheme,
              components.host?.lowercased() == Self.host,
              components.path.isEmpty || components.path == "/"
        else { throw .notALogLink }

        let parameters = Self.parameters(of: components)
        var givenNutrients: Set<Nutrient> = []
        func given(_ nutrient: Nutrient) throws(LogLinkError) -> Double? {
            let value = try Self.number(nutrient, in: parameters)
            if value != nil { givenNutrients.insert(nutrient) }
            return value
        }
        let calories = try given(.calories)
        let protein = try given(.protein)
        let carbs = try given(.carbs)
        let fat = try given(.fat)
        let fiber = try given(.fiber)
        let sugar = try given(.sugar)
        let sodium = try given(.sodium)
        let saturatedFat = try given(.saturatedFat)
        let nutrition = Nutrition(
            macros: Macros(calories: calories ?? 0, protein: protein ?? 0, carbs: carbs ?? 0, fat: fat ?? 0),
            fiber: fiber,
            sugar: sugar,
            sodium: sodium,
            saturatedFat: saturatedFat
        )
        guard nutrition.hasSomeNutrition else { throw .noNutrition }

        self.nutrition = nutrition
        self.givenNutrients = givenNutrients
        self.servings = try Self.servings(in: parameters)
        name = Self.text(.name, in: parameters)
        source = Self.text(.source, in: parameters)
        meal = try Self.meal(in: parameters)
        day = try Self.day(in: parameters, calendar: calendar)
        estimated = try Self.flag(.estimated, in: parameters) ?? false
    }
}

extension LogLink {
    /// One of the values a Log link can carry, in its query's spelling.
    public enum Nutrient: String, CaseIterable, Hashable, Sendable {
        case calories
        case protein
        case carbs
        case fat
        case fiber
        case sugar
        case sodium
        case saturatedFat

        /// The four a Quick add always carries, in the order the app shows and logs them.
        public static let macros: [Nutrient] = [.calories, .protein, .carbs, .fat]
    }

    /// The parameters a Log link can carry besides its Nutrients, in their query's spelling.
    private enum Key: String {
        case name
        case servings
        case meal
        case day
        case source
        case estimated
    }

    static let scheme = "macromajor"
    static let host = "log"

    /// The entry name for `servings`; `nil` when the link had no name. Numbers and the word
    /// "servings" are localized, and the count keeps up to two decimals as typed.
    public func entryName(for servings: Double, locale: Locale = .current) -> String? {
        guard let name else { return nil }
        guard servings != 1 else { return name }
        let count = servings.formatted(.number.precision(.fractionLength(0...2)).locale(locale))
        return String(
            localized: "\(name) (\(count) servings)",
            locale: locale,
            comment: "A Log link's entry name with the number of servings, such as \"Shakshuka (1.5 servings)\". The first placeholder is the meal's name, the second the serving count."
        )
    }

    private static func parameters(of components: URLComponents) -> [String: String] {
        var parameters: [String: String] = [:]
        for item in components.queryItems ?? [] {
            if let value = item.value, !value.isEmpty { parameters[item.name] = value }
        }
        return parameters
    }

    private static func text(_ key: Key, in parameters: [String: String]) -> String? {
        text(key.rawValue, in: parameters)
    }

    private static func text(_ key: String, in parameters: [String: String]) -> String? {
        guard let text = parameters[key]?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else {
            return nil
        }
        return text
    }

    private static func number(_ nutrient: Nutrient, in parameters: [String: String]) throws(LogLinkError) -> Double? {
        guard let text = text(nutrient.rawValue, in: parameters) else { return nil }
        guard let value = Double(text), value.isFinite, value >= 0 else { throw .invalidNumber(nutrient) }
        return value
    }

    private static func servings(in parameters: [String: String]) throws(LogLinkError) -> Double {
        guard let text = text(.servings, in: parameters) else { return 1 }
        guard let value = Double(text), value.isFinite, value > 0 else { throw .invalidServings }
        return value
    }

    private static func meal(in parameters: [String: String]) throws(LogLinkError) -> Meal? {
        guard let text = text(.meal, in: parameters) else { return nil }
        guard let meal = Meal(rawValue: text.lowercased()) else { throw .invalidMeal(text) }
        return meal
    }

    private static func flag(_ key: Key, in parameters: [String: String]) throws(LogLinkError) -> Bool? {
        guard let text = text(key, in: parameters) else { return nil }
        switch text.lowercased() {
        case "true", "1": return true
        case "false", "0": return false
        default: throw .invalidFlag(key.rawValue)
        }
    }

    /// A local calendar date in strict `YYYY-MM-DD` form. The parsed date has to come back as
    /// the same Day, so a rolled-over date such as 30 February is rejected.
    private static func day(_ text: String, calendar: Calendar) -> Day? {
        let parts = text.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
              parts.allSatisfy({ $0.allSatisfy { $0.isASCII && $0.isNumber } }),
              let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2]),
              let date = calendar.date(from: DateComponents(year: year, month: month, day: day))
        else { return nil }
        let parsed = calendar.dateComponents([.year, .month, .day], from: date)
        guard parsed.year == year, parsed.month == month, parsed.day == day else { return nil }
        return Day(year: year, month: month, day: day)
    }

    private static func day(in parameters: [String: String], calendar: Calendar) throws(LogLinkError) -> Day? {
        guard let text = text(.day, in: parameters) else { return nil }
        guard let day = day(text, calendar: calendar) else { throw .invalidDay(text) }
        return day
    }
}
