import Bedrock
import SwiftUI

/// Says notifications are off for the app, so reminders can't arrive, with a way to the
/// app's notification settings: once refused, only Settings can allow them again.
struct NotificationsDeniedNote: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Label {
                Text("Notifications are off for Macro Major, so reminders can't arrive. Allow them in Settings to get reminders.")
                    .bedrockType(.callout)
                    .foregroundStyle(Colors.text)
            } icon: {
                Image(systemName: "bell.slash")
                    .foregroundStyle(Colors.warningText)
            }
            Button("Open Settings", systemImage: "gear", action: openSettings)
                .buttonStyle(.bordered)
                .bedrockType(.body)
        }
    }

    private func openSettings() {
        if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
            openURL(url)
        }
    }
}

#Preview("Light") {
    Form {
        NotificationsDeniedNote()
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    Form {
        NotificationsDeniedNote()
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
