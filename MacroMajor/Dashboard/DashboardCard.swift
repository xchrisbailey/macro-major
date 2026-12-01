import Bedrock
import SwiftUI

/// A titled card on the dashboard: a surface with a hairline border.
struct DashboardCard<Content: View>: View {
    let title: LocalizedStringResource
    @ContentBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            Text(title)
                .bedrockType(.title3)
                .foregroundStyle(Colors.text)
                .accessibilityAddTraits(.isHeader)
            content
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Colors.bgSurface, in: .rect(cornerRadius: Radius.md))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.md)
                .strokeBorder(Colors.border)
        }
    }
}

#Preview("Light") {
    DashboardCard(title: "Macros") {
        Text("Card content")
            .bedrockType(.body)
    }
    .padding(Space.s4)
    .background(Colors.bg)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    DashboardCard(title: "Macros") {
        Text("Card content")
            .bedrockType(.body)
    }
    .padding(Space.s4)
    .background(Colors.bg)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
