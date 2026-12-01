import Bedrock
import MacroMajorKit
import SwiftUI

/// The live camera when it can run; otherwise a way to search or type the barcode instead.
struct ScanStage: View {
    let access: CameraAccess
    let isScanning: Bool
    let onScan: (Barcode) -> Void
    let onUnavailable: () -> Void
    let onSearch: () -> Void
    let onEnterBarcode: () -> Void

    var body: some View {
        switch access {
        case .available:
            BarcodeScanner(isScanning: isScanning, onScan: onScan, onUnavailable: onUnavailable)
                .ignoresSafeArea()
                .accessibilityLabel("Camera viewfinder")
                .accessibilityHint("Point the camera at a barcode.")
        case .notDetermined:
            ProgressView()
        case .denied, .unsupported:
            ScanUnavailableView(access: access, onSearch: onSearch, onEnterBarcode: onEnterBarcode)
        }
    }
}

#Preview("Light") {
    ScanStage(access: .unsupported, isScanning: false, onScan: { _ in }, onUnavailable: {}, onSearch: {}, onEnterBarcode: {})
        .background(Colors.bg)
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    ScanStage(access: .denied, isScanning: false, onScan: { _ in }, onUnavailable: {}, onSearch: {}, onEnterBarcode: {})
        .background(Colors.bg)
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}
