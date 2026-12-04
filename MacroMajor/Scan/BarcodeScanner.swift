import MacroMajorKit
import SwiftUI
import Vision
import VisionKit

/// VisionKit's live scanner, reporting the first retail barcode it reads. SwiftUI has no
/// scanner of its own, so this wraps `DataScannerViewController`.
struct BarcodeScanner: UIViewControllerRepresentable {
    /// Pauses the camera while a lookup runs or another screen covers the scanner.
    var isScanning: Bool
    let onScan: (Barcode) -> Void
    /// The scanner stopped working, for example because camera access was revoked.
    let onUnavailable: () -> Void

    // UPC-A arrives as EAN-13 with a leading zero; `Barcode` treats them as the same code.
    private static let symbologies: [VNBarcodeSymbology] = [.ean13, .ean8, .upce]

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(
            recognizedDataTypes: [.barcode(symbologies: Self.symbologies)],
            qualityLevel: .balanced,
            recognizesMultipleItems: false,
            isHighFrameRateTrackingEnabled: false,
            isPinchToZoomEnabled: true,
            isGuidanceEnabled: true,
            isHighlightingEnabled: true
        )
        scanner.delegate = context.coordinator
        return scanner
    }

    func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {
        context.coordinator.parent = self
        if isScanning, !scanner.isScanning {
            do {
                try scanner.startScanning()
            } catch {
                // Starting the camera happens during a view update, so the failure has to be
                // reported after it; calling straight through would mutate state mid-update.
                Task { onUnavailable() }
            }
        } else if !isScanning, scanner.isScanning {
            scanner.stopScanning()
        }
    }

    static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Coordinator) {
        scanner.stopScanning()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        var parent: BarcodeScanner

        init(parent: BarcodeScanner) {
            self.parent = parent
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            guard parent.isScanning else { return }
            for item in addedItems {
                if case .barcode(let barcode) = item,
                   let payload = barcode.payloadStringValue,
                   let scanned = Barcode(payload) {
                    parent.onScan(scanned)
                    return
                }
            }
        }

        func dataScanner(_ dataScanner: DataScannerViewController, becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable) {
            parent.onUnavailable()
        }
    }
}
