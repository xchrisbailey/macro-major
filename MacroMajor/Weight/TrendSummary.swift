import Bedrock
import MacroMajorKit
import SwiftUI

/// Today's Trend weight and how far it moved over the past week.
struct TrendSummary: View {
    let trendWeight: Measurement<UnitMass>
    let weekChange: Measurement<UnitMass>?
    let units: UnitSystem

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text("Trend weight")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
            Text(trendWeight.bodyWeight(in: units), format: .bodyWeight)
                .bedrockType(.hero.numeric)
                .foregroundStyle(Colors.text)
            if let weekChange {
                Text("\(weekChange.bodyWeight(in: units), format: .bodyWeightChange) in 7 days")
                    .bedrockType(.callout.numeric)
                    .foregroundStyle(Colors.textMuted)
            }
        }
        .padding(.vertical, Space.s2)
        .accessibilityElement(children: .combine)
    }
}

#Preview("Light") {
    List {
        TrendSummary(
            trendWeight: Measurement(value: 81.3, unit: .kilograms),
            weekChange: Measurement(value: -0.42, unit: .kilograms),
            units: .metric
        )
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    List {
        TrendSummary(trendWeight: Measurement(value: 81.3, unit: .kilograms), weekChange: nil, units: .imperial)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
