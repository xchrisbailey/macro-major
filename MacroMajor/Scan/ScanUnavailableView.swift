import Bedrock
import SwiftUI

/// Shown instead of the camera when the scanner can't run: offers search and typing the
/// barcode, plus Settings when the user turned camera access off.
struct ScanUnavailableView: View {
    let access: CameraAccess
    let onSearch: () -> Void
    let onEnterBarcode: () -> Void
    @Environment(\.openURL) private var openURL

    var body: some View {
        ContentUnavailableView {
            switch access {
            case .denied:
                Label("Camera access is off", systemImage: "camera")
            default:
                Label("Can't scan here", systemImage: "barcode.viewfinder")
            }
        } description: {
            switch access {
            case .denied:
                Text("Allow camera access in Settings to scan barcodes, or search for the food instead.")
            default:
                Text("This device can't scan barcodes. Search for the food, or type its barcode.")
            }
        } actions: {
            Button("Search Foods", systemImage: "magnifyingglass", action: onSearch)
                .buttonStyle(.borderedProminent)
            Button("Enter Barcode", systemImage: "number", action: onEnterBarcode)
                .buttonStyle(.bordered)
            if access == .denied {
                Button("Open Settings", systemImage: "gear", action: openSettings)
                    .buttonStyle(.bordered)
            }
        }
    }

    private func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            openURL(url)
        }
    }
}

#Preview("Unsupported, light") {
    ScanUnavailableView(access: .unsupported, onSearch: {}, onEnterBarcode: {})
        .background(Colors.bg)
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}

#Preview("Denied, dark") {
    ScanUnavailableView(access: .denied, onSearch: {}, onEnterBarcode: {})
        .background(Colors.bg)
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}
