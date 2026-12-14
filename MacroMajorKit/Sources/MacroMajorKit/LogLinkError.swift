/// Why a `macromajor://log` **Log link** can't be offered for logging.
public enum LogLinkError: Error, Hashable, Sendable {
    /// The URL isn't a `macromajor://log` link, such as another scheme, host or path.
    case notALogLink
    /// A nutrient was present but wasn't a finite number of zero or more.
    case invalidNumber(LogLink.Nutrient)
    /// Servings were present but weren't a finite number above zero.
    case invalidServings
    /// The Meal wasn't one of the four the app has.
    case invalidMeal(String)
    /// The Day wasn't a real `YYYY-MM-DD` date.
    case invalidDay(String)
    /// A true/false flag wasn't written as `true`/`false` or `1`/`0`.
    case invalidFlag(String)
    /// The link carried nothing a person could have eaten.
    case noNutrition
}
