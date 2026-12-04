import Bedrock
import SwiftUI

/// A title with a number lined up on the trailing edge.
struct TargetRow: View {
    let title: LocalizedStringResource
    let value: Text

    var body: some View {
        LabeledContent {
            value
                .bedrockType(.body.numeric)
                .foregroundStyle(Colors.text)
        } label: {
            Text(title)
                .bedrockType(.body)
                .foregroundStyle(Colors.text)
        }
    }
}

#Preview("Light") {
    Form {
        TargetRow(title: "Calories", value: Text(2209.0.kilocalories, format: .kilocalories))
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    Form {
        TargetRow(title: "Protein", value: Text(160.0.grams, format: .grams))
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
