import Bedrock
import MacroMajorKit
import SwiftUI

/// Protein, carbs and fat eaten against their targets, laid out by whichever stack contains them.
struct MacroRingRows: View {
    let eaten: Macros
    let targets: Targets

    var body: some View {
        MacroRing(title: "Protein", eaten: eaten.protein, target: targets.macros.protein, tint: Palette.teal500)
        MacroRing(title: "Carbs", eaten: eaten.carbs, target: targets.macros.carbs, tint: Palette.sky500)
        MacroRing(title: "Fat", eaten: eaten.fat, target: targets.macros.fat, tint: Palette.plum500)
    }
}

#Preview("Light") {
    VStack(alignment: .leading, spacing: Space.s3) {
        MacroRingRows(eaten: Macros(calories: 1900, protein: 132, carbs: 213, fat: 93.5), targets: Targets(calories: 2200, protein: 160, carbs: 220, fat: 70))
    }
    .padding(Space.s4)
    .background(Colors.bgSurface)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    VStack(alignment: .leading, spacing: Space.s3) {
        MacroRingRows(eaten: Macros(calories: 1900, protein: 132, carbs: 213, fat: 93.5), targets: Targets(calories: 2200, protein: 160, carbs: 220, fat: 70))
    }
    .padding(Space.s4)
    .background(Colors.bgSurface)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
