import Bedrock
import MacroMajorKit
import SwiftUI

/// A floating status while a scanned barcode is looked up.
struct LookupProgress: View {
    let barcode: Barcode

    @Environment(\.bedrockFontSet) private var fontSet
    @Environment(\.legibilityWeight) private var legibilityWeight

    // `.bedrockType` returns a view, which can't be interpolated into Text, so the digits
    // take the same style as a plain Font.
    private var digits: Text {
        Text(barcode.digits)
            .font(.bedrock(.body.numeric, fontSet: fontSet, bold: legibilityWeight == .bold))
    }

    var body: some View {
        HStack(spacing: Space.s3) {
            ProgressView()
            Text(
                "Looking up \(digits)",
                comment: "Shown while a scanned barcode is looked up. The placeholder is the barcode's digits."
            )
                .bedrockType(.body)
                .foregroundStyle(Colors.text)
        }
        .padding(.horizontal, Space.s5)
        .padding(.vertical, Space.s3)
        .glassEffect(.regular, in: .capsule)
        .padding(Space.s6)
        .accessibilityElement(children: .combine)
    }
}

#Preview("Light") {
    LookupProgress(barcode: Barcode("3017624010701")!)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Colors.bg)
        .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    LookupProgress(barcode: Barcode("0012345678905")!)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Colors.bg)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}
