import Bedrock
import SwiftUI

/// A ring that fills clockwise from the top as something is eaten toward its target, and
/// turns to the warning colour once the target is passed. Decorative: the views that use it
/// carry the accessible label and value.
struct ProgressRing: View {
    let eaten: Double
    let target: Double
    let tint: Color
    let lineWidth: Double

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor

    /// How much of the ring is filled. A zero target is full as soon as anything is eaten.
    private var fraction: Double {
        guard target > 0 else { return eaten > 0 ? 1 : 0 }
        return min(max(eaten / target, 0), 1)
    }

    private var isOver: Bool { eaten > target }

    /// Dashes over the target, so "over" doesn't rely on the warning colour alone.
    private var strokeStyle: StrokeStyle {
        StrokeStyle(
            lineWidth: lineWidth,
            lineCap: .round,
            dash: isOver && differentiateWithoutColor ? [lineWidth * 0.6, lineWidth * 1.4] : []
        )
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Colors.bgMuted, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(isOver ? Colors.warning : tint, style: strokeStyle)
                .rotationEffect(.degrees(-90))
        }
        .padding(lineWidth / 2)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: fraction)
        .accessibilityHidden(true)
    }
}

#Preview("Light") {
    HStack(spacing: Space.s4) {
        ProgressRing(eaten: 1050, target: 2200, tint: Colors.primary, lineWidth: 12)
        ProgressRing(eaten: 82, target: 70, tint: Palette.plum500, lineWidth: 12)
        ProgressRing(eaten: 0, target: 160, tint: Palette.teal500, lineWidth: 12)
    }
    .frame(height: 96)
    .padding(Space.s4)
    .background(Colors.bgSurface)
}

#Preview("Dark") {
    HStack(spacing: Space.s4) {
        ProgressRing(eaten: 1050, target: 2200, tint: Colors.primary, lineWidth: 12)
        ProgressRing(eaten: 82, target: 70, tint: Palette.plum500, lineWidth: 12)
        ProgressRing(eaten: 0, target: 160, tint: Palette.teal500, lineWidth: 12)
    }
    .frame(height: 96)
    .padding(Space.s4)
    .background(Colors.bgSurface)
    .preferredColorScheme(.dark)
}
