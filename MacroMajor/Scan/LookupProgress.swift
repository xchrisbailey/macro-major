import Bedrock
import MacroMajorKit
import SwiftUI

/// A floating status while a scanned barcode is looked up.
struct LookupProgress: View {
    let barcode: Barcode

    var body: some View {
        HStack(spacing: Space.s3) {
            ProgressView()
            Text("Looking up \(Text(barcode.digits).bedrockType(.body.numeric))")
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
