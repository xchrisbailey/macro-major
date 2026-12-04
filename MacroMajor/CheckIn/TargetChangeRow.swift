import Bedrock
import SwiftUI

/// A target's current value and the proposed one, lined up on the trailing edge.
struct TargetChangeRow: View {
    let title: LocalizedStringResource
    let current: Text?
    let proposed: Text

    var body: some View {
        LabeledContent {
            HStack(spacing: Space.s2) {
                if let current {
                    current
                        .foregroundStyle(Colors.textMuted)
                    Image(systemName: "arrow.forward")
                        .foregroundStyle(Colors.textMuted)
                        .accessibilityHidden(true)
                }
                proposed
                    .foregroundStyle(Colors.text)
            }
            .bedrockType(.body.numeric)
        } label: {
            Text(title)
                .bedrockType(.body)
                .foregroundStyle(Colors.text)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(accessibilityValue)
    }

    private var accessibilityValue: Text {
        if let current {
            Text("from \(current) to \(proposed)")
        } else {
            proposed
        }
    }
}

#Preview("Light") {
    Form {
        TargetChangeRow(
            title: "Calories",
            current: Text(2209.0.kilocalories, format: .kilocalories),
            proposed: Text(2009.0.kilocalories, format: .kilocalories)
        )
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    Form {
        TargetChangeRow(title: "Protein", current: nil, proposed: Text(160.0.grams, format: .grams))
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
