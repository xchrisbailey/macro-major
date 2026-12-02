import Bedrock
import SwiftUI

/// Calories left on the Day shown, the largest number on the Today view.
struct RemainingCalories: View {
    let remaining: Double
    let target: Double

    private var isOver: Bool { remaining < 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(abs(remaining).kilocalories, format: .kilocalories)
                .bedrockType(.display.numeric)
                .foregroundStyle(isOver ? Colors.warningText : Colors.text)
            Group {
                if isOver {
                    Text("over \(target.kilocalories, format: .kilocalories)")
                } else {
                    Text("left of \(target.kilocalories, format: .kilocalories)")
                }
            }
            .bedrockType(.callout)
            .foregroundStyle(Colors.textMuted)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("Light") {
    VStack(alignment: .leading, spacing: Space.s4) {
        RemainingCalories(remaining: 1150, target: 2200)
        RemainingCalories(remaining: -150, target: 1800)
    }
    .padding(Space.s4)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    VStack(alignment: .leading, spacing: Space.s4) {
        RemainingCalories(remaining: 1150, target: 2200)
        RemainingCalories(remaining: -150, target: 1800)
    }
    .padding(Space.s4)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
