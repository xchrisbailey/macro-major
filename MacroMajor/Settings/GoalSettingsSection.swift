import Bedrock
import MacroMajorKit
import SwiftUI

/// The Goal, which sets Targets from the current Expenditure as soon as it changes.
struct GoalSettingsSection: View {
    @Binding var goal: Goal
    let expenditure: Double?
    /// What the current Goal gives, to say when the calorie floor holds it up.
    let calorieTarget: CalorieTarget?
    let units: UnitSystem

    var body: some View {
        Section {
            if expenditure != nil {
                GoalPickers(goal: $goal, units: units)
                if let calorieTarget, calorieTarget.isRaisedToFloor {
                    CalorieFloorNote(calorieTarget: calorieTarget)
                }
            } else {
                Text("Run the setup calculator to estimate your Expenditure, or keep logging: your first Check-in, two weeks after your first Log entry, estimates it too. Your Goal then sets your Targets from it.")
                    .bedrockType(.body)
                    .foregroundStyle(Colors.textMuted)
            }
        } header: {
            Text("Goal")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            if let expenditure {
                Text("Changing your Goal sets Targets from today, from your Expenditure of \(expenditure.kilocalories, format: .kilocalories) a day.")
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
        }
        .listRowBackground(Colors.bgSurface)
    }
}

#Preview("Light") {
    @Previewable @State var goal = Goal(.lose, weeklyRate: Measurement(value: 0.5, unit: .kilograms))
    Form {
        GoalSettingsSection(
            goal: $goal,
            expenditure: 1614,
            calorieTarget: CalorieTarget(proposed: 1064, restingEnergy: 1345.25),
            units: .metric
        )
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    @Previewable @State var goal = Goal.maintain
    Form {
        GoalSettingsSection(goal: $goal, expenditure: nil, calorieTarget: nil, units: .imperial)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
