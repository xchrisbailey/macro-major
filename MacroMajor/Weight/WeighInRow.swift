import Bedrock
import MacroMajorKit
import SwiftUI

/// When a Weigh-in was taken and what it read.
struct WeighInRow: View {
    let weighIn: WeighIn
    let units: UnitSystem

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
            Text(weighIn.weighedAt, format: .dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute())
                .bedrockType(.body)
                .foregroundStyle(Colors.text)
            Spacer(minLength: Space.s2)
            Text(weighIn.weight.bodyWeight(in: units), format: .bodyWeight)
                .bedrockType(.body.numeric)
                .foregroundStyle(Colors.text)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("Light") {
    let logbook = Logbook.previewWithWeighIns()
    List {
        ForEach((try? logbook.weightHistory())?.weighIns.suffix(3) ?? []) { weighIn in
            WeighInRow(weighIn: weighIn, units: .metric)
        }
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.previewWithWeighIns()
    List {
        ForEach((try? logbook.weightHistory())?.weighIns.suffix(3) ?? []) { weighIn in
            WeighInRow(weighIn: weighIn, units: .imperial)
        }
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
