import Bedrock
import MacroMajorKit
import SwiftUI

/// The Macro split's title and its rules in the user's units.
struct MacroSplitRow: View {
    let macroSplit: MacroSplit
    let units: UnitSystem

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text("Macro split")
                .bedrockType(.body)
                .foregroundStyle(Colors.text)
            Text(macroSplit.summary(in: units))
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
    }
}

#Preview("Light") {
    List {
        MacroSplitRow(macroSplit: .default, units: .metric)
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    List {
        MacroSplitRow(macroSplit: .default, units: .imperial)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
