import Foundation
import FoundationModels

/// Whether Text log is offered. Hidden unless the on-device model is ready and the app's
/// language is English (v1), so the user never meets a dead end.
enum TextLogAvailability {
    /// Reads the Observable system model, so a view checking this updates when the model
    /// finishes downloading or Apple Intelligence is turned off.
    static var isAvailable: Bool {
        #if DEBUG
        if DebugLaunchOptions.usesCannedTextLog { return true }
        #endif
        let model = SystemLanguageModel.default
        return model.isAvailable
            && Locale.current.language.languageCode == .english
            && model.supportsLocale(Locale(identifier: "en"))
    }
}
