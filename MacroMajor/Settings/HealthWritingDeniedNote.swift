import Bedrock
import SwiftUI

/// Says Health isn't letting the app write, and where to change that. Health never says
/// whether reading is allowed, so only writing is reported.
struct HealthWritingDeniedNote: View {
    var body: some View {
        Label {
            Text("Health isn't allowing Macro Major to write. Turn it on in the Health app under Sharing, Apps, Macro Major.")
                .bedrockType(.callout)
                .foregroundStyle(Colors.text)
        } icon: {
            Image(systemName: "exclamationmark.triangle")
                .foregroundStyle(Colors.warningText)
        }
    }
}

#Preview("Light") {
    Form {
        HealthWritingDeniedNote()
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    Form {
        HealthWritingDeniedNote()
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
