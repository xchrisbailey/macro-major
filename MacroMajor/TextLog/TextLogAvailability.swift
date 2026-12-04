import Foundation
import FoundationModels
import OSLog

/// Whether Text log is offered. Hidden unless the on-device model is ready and the app's
/// language is English (v1), so the user never meets a dead end.
enum TextLogAvailability {
    /// Reads the Observable system model, so a view checking this updates when the model
    /// finishes downloading or Apple Intelligence is turned off.
    static func isAvailable(in locale: Locale) -> Bool {
        #if DEBUG
        if DebugLaunchOptions.usesCannedTextLog { return true }
        #endif
        let model = SystemLanguageModel.default
        return model.isAvailable
            && locale.language.languageCode == .english
            && model.supportsLocale(Locale(identifier: "en"))
    }

    #if DEBUG
    /// Logs why Text log is hidden, for simulator checks: `log stream --predicate 'category == "TextLog"'`.
    static func logAvailability() {
        let model = SystemLanguageModel.default
        Logger.textLog.info("Model availability: \(String(describing: model.availability), privacy: .public); supports English: \(model.supportsLocale(Locale(identifier: "en")))")
    }
    #endif
}
