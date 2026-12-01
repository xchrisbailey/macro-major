import Bedrock
import SwiftUI

/// The full text of a licence shipped in the bundle.
struct LicenseTextView: View {
    let license: BundledLicense

    @State private var text: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                Link(license.homepage.host() ?? license.name, destination: license.homepage)
                    .bedrockType(.body)
                if let text {
                    Text(text)
                        .bedrockType(.callout)
                        .foregroundStyle(Colors.text)
                        .textSelection(.enabled)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Space.s4)
        }
        .background(Colors.bg)
        .navigationTitle(license.name)
        .navigationBarTitleDisplayMode(.inline)
        .task { text = license.text() }
    }
}

#Preview("Light") {
    NavigationStack {
        LicenseTextView(license: .grdb)
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    NavigationStack {
        LicenseTextView(license: .katagami)
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
