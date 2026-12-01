import Bedrock
import MacroMajorKit
import SwiftUI

/// Runs the setup calculator again, with when it last ran and the height and weight it used.
struct SetupSettingsSection: View {
    let lastSetup: SetupAnswers?
    let setupDate: Date?
    let units: UnitSystem
    let onRunSetup: () -> Void

    var body: some View {
        Section {
            Button(buttonTitle, systemImage: "function", action: onRunSetup)
        } header: {
            Text("Setup calculator")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            if let lastSetup, let setupDate {
                Text("Last run on \(setupDate, format: .dateTime.day().month().year()) with a height of \(lastSetup.height.formattedHeight(in: units)) and a weight of \(lastSetup.weight.bodyWeight(in: units), format: .bodyWeight). Running it again replaces today's Targets.")
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            } else {
                Text("Estimates your Expenditure and sets Targets from your Goal.")
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
        }
        .listRowBackground(Colors.bgSurface)
    }

    private var buttonTitle: LocalizedStringResource {
        lastSetup == nil ? "Run Setup Calculator" : "Run Setup Again"
    }
}

#Preview("Light") {
    Form {
        SetupSettingsSection(
            lastSetup: SetupAnswers(
                sex: .male,
                age: 30,
                height: Measurement(value: 180, unit: .centimeters),
                weight: Measurement(value: 80, unit: .kilograms),
                activityLevel: .moderatelyActive,
                goal: .maintain,
                unitSystem: .imperial
            ),
            setupDate: .now,
            units: .imperial,
            onRunSetup: {}
        )
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    Form {
        SetupSettingsSection(lastSetup: nil, setupDate: nil, units: .metric, onRunSetup: {})
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
