import AVFoundation
import VisionKit

/// Whether the live barcode scanner can run, and if not, why.
enum CameraAccess: Equatable {
    case available
    /// The user hasn't been asked yet.
    case notDetermined
    /// The user turned camera access off, or a profile or Screen Time blocks it.
    case denied
    /// No camera or no scanning support, such as on the Simulator or older hardware.
    case unsupported

    static var current: CameraAccess {
        guard DataScannerViewController.isSupported else { return .unsupported }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: return DataScannerViewController.isAvailable ? .available : .denied
        case .notDetermined: return .notDetermined
        default: return .denied
        }
    }

    /// Shows the system's camera prompt, then the answer.
    static func request() async -> CameraAccess {
        _ = await AVCaptureDevice.requestAccess(for: .video)
        return current
    }
}
