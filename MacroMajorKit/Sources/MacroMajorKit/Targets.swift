/// The calories, protein, carbs and fat the user aims for each Day.
public struct Targets: Hashable, Sendable {
    public var macros: Macros

    public init(macros: Macros) {
        self.macros = macros
    }

    public init(calories: Double, protein: Double, carbs: Double, fat: Double) {
        self.init(macros: Macros(calories: calories, protein: protein, carbs: carbs, fat: fat))
    }
}
