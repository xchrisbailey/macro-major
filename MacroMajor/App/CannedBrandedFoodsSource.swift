#if DEBUG
import Foundation
import MacroMajorKit

/// Holds the branded foods asset pack in one state, so the "still downloading" and "not
/// downloaded" notes can be checked on the Simulator, where there's no Apple-hosted pack:
/// `-debugBrandedFoods downloading` or `-debugBrandedFoods notDownloaded`.
final class CannedBrandedFoodsSource: BrandedFoodsPackSource {
    enum Mode: String {
        case downloading
        case notDownloaded
    }

    struct Offline: Error {}

    let mode: Mode

    init(mode: Mode) {
        self.mode = mode
    }

    func localIndexURL() -> URL? { nil }

    func download() async throws {
        switch mode {
        case .downloading:
            // Never finishes, like a large download on a slow network.
            try await Task.sleep(for: .seconds(60 * 60 * 24))
        case .notDownloaded:
            throw Offline()
        }
    }

    func checkForUpdates() async throws {}

    func updates() -> AsyncStream<BrandedFoodsPackUpdate> {
        AsyncStream { continuation in
            if mode == .downloading {
                continuation.yield(.downloading(fractionCompleted: 0.42))
            }
        }
    }
}

extension DebugLaunchOptions {
    /// Holds the branded foods asset pack in one state instead of using Background Assets.
    static var brandedFoods: CannedBrandedFoodsSource.Mode? {
        UserDefaults.standard.string(forKey: "debugBrandedFoods").flatMap(CannedBrandedFoodsSource.Mode.init(rawValue:))
    }
}
#endif
