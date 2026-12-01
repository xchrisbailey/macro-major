import Bedrock
import MacroMajorKit
import SwiftUI

/// Metric or imperial, for weight and height.
struct UnitsSection: View {
    @Binding var units: UnitSystem

    var body: some View {
        Section {
            Picker("Units", selection: $units) {
                ForEach(UnitSystem.allCases) { units in
                    Text(units.systemTitle).tag(units)
                }
            }
            .pickerStyle(.segmented)
        } header: {
            Text("Units")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            Text("Weight and height show in these units everywhere. Energy is always kcal.")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }
}

#Preview("Light") {
    @Previewable @State var units = UnitSystem.metric
    Form {
        UnitsSection(units: $units)
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    @Previewable @State var units = UnitSystem.imperial
    Form {
        UnitsSection(units: $units)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
