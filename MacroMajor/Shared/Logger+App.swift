import OSLog

extension Logger {
    static let textLog = Logger(subsystem: "com.xchrisbailey.MacroMajor", category: "TextLog")
    static let export = Logger(subsystem: "com.xchrisbailey.MacroMajor", category: "Export")
    nonisolated static let foodData = Logger(subsystem: "com.xchrisbailey.MacroMajor", category: "FoodData")
    nonisolated static let health = Logger(subsystem: "com.xchrisbailey.MacroMajor", category: "Health")
    nonisolated static let reminders = Logger(subsystem: "com.xchrisbailey.MacroMajor", category: "Reminders")
}
