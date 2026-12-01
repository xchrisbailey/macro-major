import Bedrock
import SwiftUI

/// Grams left of one Macro's target.
struct RemainingMacro: View {
    let title: LocalizedStringResource
    let remaining: Double
    let target: Double

    private var isOver: Bool { remaining < 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(title)
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
            Text(abs(remaining).grams, format: .grams)
                .bedrockType(.title3.numeric)
                .foregroundStyle(isOver ? Colors.warningText : Colors.text)
            Group {
                if isOver {
                    Text("over \(target.grams, format: .grams)")
                } else {
                    Text("left of \(target.grams, format: .grams)")
                }
            }
            .bedrockType(.caption)
            .foregroundStyle(Colors.textMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

#Preview("Light") {
    HStack(alignment: .top) {
        RemainingMacro(title: "Protein", remaining: 90, target: 160)
        RemainingMacro(title: "Fat", remaining: -12.5, target: 70)
    }
    .padding(Space.s4)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    HStack(alignment: .top) {
        RemainingMacro(title: "Protein", remaining: 90, target: 160)
        RemainingMacro(title: "Fat", remaining: -12.5, target: 70)
    }
    .padding(Space.s4)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
