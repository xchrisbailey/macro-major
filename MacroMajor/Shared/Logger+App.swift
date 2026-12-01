import OSLog

extension Logger {
    static let textLog = Logger(subsystem: "com.xchrisbailey.MacroMajor", category: "TextLog")
    static let foodData = Logger(subsystem: "com.xchrisbailey.MacroMajor", category: "FoodData")
    nonisolated static let health = Logger(subsystem: "com.xchrisbailey.MacroMajor", category: "Health")
}
