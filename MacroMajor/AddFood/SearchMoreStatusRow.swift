import Bedrock
import SwiftUI

/// One row saying how "Search more" went when there are no products to list: nothing found,
/// or why Open Food Facts couldn't be searched.
struct SearchMoreStatusRow: View {
    let title: Text
    var message: LocalizedStringResource?
    let systemImage: String
    /// Tints the icon as a warning, for states the user has to wait out or fix.
    var isWarning = false

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: Space.s1) {
                title
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
                if let message {
                    Text(message)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
            }
        } icon: {
            Image(systemName: systemImage)
                .foregroundStyle(isWarning ? Colors.warningText : Colors.textMuted)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("Light") {
    List {
        SearchMoreStatusRow(title: Text("Open Food Facts has nothing for “skyr”."), systemImage: "magnifyingglass")
        SearchMoreStatusRow(
            title: Text("Too many searches for now"),
            message: "Open Food Facts allows a few searches a minute. Try again after 6:33 PM.",
            systemImage: "hourglass",
            isWarning: true
        )
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    List {
        SearchMoreStatusRow(
            title: Text("You're offline"),
            message: "Connect to the internet to search Open Food Facts.",
            systemImage: "wifi.slash",
            isWarning: true
        )
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
