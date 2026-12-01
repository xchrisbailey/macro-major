import Bedrock
import MacroMajorKit
import SwiftUI

/// Tells the user a scanned barcode wasn't found and that the Custom food will be tied to it.
struct ScannedBarcodeSection: View {
    let barcode: Barcode

    var body: some View {
        Section {
            LabeledContent("Barcode") {
                Text(barcode.digits)
                    .bedrockType(.body.numeric)
                    .foregroundStyle(Colors.textMuted)
            }
        } footer: {
            Text("No food has this barcode yet. Copy the label's values, and scanning it next time finds this food.")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }
}

#Preview("Light") {
    Form {
        ScannedBarcodeSection(barcode: Barcode("0012345678905")!)
    }
    .scrollContentBackground(.hidden)
    .background(Colors.bg)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    Form {
        ScannedBarcodeSection(barcode: Barcode("96385074")!)
    }
    .scrollContentBackground(.hidden)
    .background(Colors.bg)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
