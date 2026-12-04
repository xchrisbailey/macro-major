import Bedrock
import SwiftUI

/// Grams eaten of one Macro against its target.
struct MacroRing: View {
    let title: LocalizedStringResource
    let eaten: Double
    let target: Double
    let tint: Color

    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor

    @ScaledMetric(relativeTo: .body) private var diameter = 44.0
    @ScaledMetric(relativeTo: .body) private var lineWidth = 7.0

    private var isOver: Bool { eaten > target }

    var body: some View {
        HStack(spacing: Space.s3) {
            ProgressRing(eaten: eaten, target: target, tint: tint, lineWidth: lineWidth)
                .frame(width: diameter, height: diameter)
            VStack(alignment: .leading, spacing: Space.s1) {
                HStack(spacing: Space.s1) {
                    Text(title)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                    if isOver && differentiateWithoutColor {
                        Text("over")
                            .bedrockType(.caption)
                            .foregroundStyle(Colors.warningText)
                    }
                }
                HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                    Text(eaten.grams, format: .grams)
                        .bedrockType(.callout.numeric)
                        .foregroundStyle(isOver ? Colors.warningText : Colors.text)
                    Text("of \(target.grams, format: .grams)")
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(accessibilityValue)
    }

    private var accessibilityValue: Text {
        let progress = Text("\(eaten.grams, format: .grams) of \(target.grams, format: .grams)")
        if isOver {
            return Text("\(progress), \((eaten - target).grams, format: .grams) over")
        } else {
            return Text("\(progress), \((target - eaten).grams, format: .grams) left")
        }
    }
}

#Preview("Light") {
    VStack(spacing: Space.s3) {
        MacroRing(title: "Protein", eaten: 70, target: 160, tint: Palette.teal500)
        MacroRing(title: "Fat", eaten: 82.5, target: 70, tint: Palette.plum500)
    }
    .padding(Space.s4)
    .background(Colors.bgSurface)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    VStack(spacing: Space.s3) {
        MacroRing(title: "Protein", eaten: 70, target: 160, tint: Palette.teal500)
        MacroRing(title: "Fat", eaten: 82.5, target: 70, tint: Palette.plum500)
    }
    .padding(Space.s4)
    .background(Colors.bgSurface)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
