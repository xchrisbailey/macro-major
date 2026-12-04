import Bedrock
import MacroMajorKit
import SwiftUI

/// One editable Measure: its name and the weight of one, in grams.
struct MeasureDraftRow: View {
    @Binding var measure: MeasureDraft

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Room for a weight such as "1250.5", growing with Dynamic Type.
    @ScaledMetric(relativeTo: .body) private var weightFieldWidth = Space.s16 + Space.s4

    /// Side by side normally; stacked at accessibility sizes so the weight doesn't squeeze the name.
    private var layout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s2))
            : AnyLayout(HStackLayout(spacing: Space.s3))
    }

    var body: some View {
        layout {
            nameField
            weightField
        }
        // Two fields in one row: keep the separator at the row's leading edge.
        .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
    }

    private var nameField: some View {
        TextField("Measure name", text: $measure.name, prompt: Text("slice"))
            .textInputAutocapitalization(.never)
            .bedrockType(.body)
    }

    private var weightField: some View {
        HStack(spacing: Space.s1) {
            TextField("Weight of one, in grams", value: $measure.grams, format: .number, prompt: Text(verbatim: "0"))
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .bedrockType(.body.numeric)
                .frame(width: weightFieldWidth)
            Text("g")
                .bedrockType(.callout)
                .foregroundStyle(Colors.textMuted)
                .accessibilityHidden(true)
        }
        .fixedSize(horizontal: true, vertical: false)
    }
}

#Preview("Light") {
    @Previewable @State var measure = MeasureDraft(Measure(name: "slice", grams: 38))
    Form {
        MeasureDraftRow(measure: $measure)
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    @Previewable @State var measure = MeasureDraft()
    Form {
        MeasureDraftRow(measure: $measure)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
