import Bedrock
import SwiftUI

/// Calories eaten against the Day's calorie target, with what's left in the middle.
struct CalorieRing: View {
    let eaten: Double
    let target: Double

    @ScaledMetric(relativeTo: .title2) private var diameter = 160.0
    @ScaledMetric(relativeTo: .title2) private var lineWidth = 14.0

    private var remaining: Double { target - eaten }
    private var isOver: Bool { remaining < 0 }

    var body: some View {
        ZStack {
            ProgressRing(eaten: eaten, target: target, tint: Colors.primary, lineWidth: lineWidth)
            VStack(spacing: Space.s1) {
                Text(abs(remaining).kilocalories, format: .kilocalories)
                    .bedrockType(.title2.numeric)
                    .foregroundStyle(isOver ? Colors.warningText : Colors.text)
                Text(isOver ? "over" : "left")
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(.horizontal, lineWidth + Space.s2)
        }
        .frame(width: diameter, height: diameter)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Calories"))
        .accessibilityValue(accessibilityValue)
    }

    private var accessibilityValue: Text {
        let progress = Text("\(eaten.kilocalories, format: .kilocalories) of \(target.kilocalories, format: .kilocalories)")
        if isOver {
            return Text("\(progress), \(abs(remaining).kilocalories, format: .kilocalories) over")
        } else {
            return Text("\(progress), \(remaining.kilocalories, format: .kilocalories) left")
        }
    }
}

#Preview("Light") {
    HStack(spacing: Space.s6) {
        CalorieRing(eaten: 1050, target: 2200)
        CalorieRing(eaten: 1950, target: 1800)
    }
    .padding(Space.s4)
    .background(Colors.bgSurface)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    HStack(spacing: Space.s6) {
        CalorieRing(eaten: 1050, target: 2200)
        CalorieRing(eaten: 1950, target: 1800)
    }
    .padding(Space.s4)
    .background(Colors.bgSurface)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
