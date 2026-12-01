import MacroMajorKit

extension TextLog {
    /// Text log on the on-device model, matching with the app's search.
    static func onDevice(search: FoodSearch) -> TextLog {
        #if DEBUG
        if DebugLaunchOptions.usesCannedTextLog {
            return TextLog(parser: CannedTextLogParser(), search: search)
        }
        #endif
        return TextLog(parser: OnDeviceTextLogParser(), search: search)
    }

    /// Loads the on-device model while the user is still typing.
    static func prewarmOnDevice() {
        #if DEBUG
        if DebugLaunchOptions.usesCannedTextLog { return }
        #endif
        OnDeviceTextLogParser.prewarm()
    }
}
