import Bedrock
import MacroMajorKit
import SwiftUI

/// Lose, maintain or gain, and the weekly rate when losing or gaining.
struct GoalPickers: View {
    @Binding var goal: Goal
    let units: UnitSystem

    var body: some View {
        Picker("Goal", selection: $goal.direction) {
            ForEach(Goal.Direction.allCases) { direction in
                Text(direction.title).tag(direction)
            }
        }
        .pickerStyle(.segmented)
        .onChange(of: goal.direction, fillInWeeklyRate)

        if goal.direction != .maintain {
            Picker(selection: $goal.weeklyRate) {
                ForEach(WeeklyRate.options(for: units, including: goal.weeklyRate), id: \.value) { rate in
                    Text("\(rate.converted(to: units.bodyWeightUnit), format: .weeklyRate) a week")
                        .bedrockType(.body.numeric)
                        .tag(rate)
                }
            } label: {
                Text("Weekly rate")
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
            }
        }
    }

    /// Gives losing or gaining a rate the first time it's picked.
    private func fillInWeeklyRate() {
        if goal.direction != .maintain, goal.weeklyRate.value <= 0 {
            goal.weeklyRate = WeeklyRate.standard(for: units)
        }
    }
}

#Preview("Light") {
    @Previewable @State var goal = Goal(.lose, weeklyRate: Measurement(value: 0.5, unit: .kilograms))
    Form {
        GoalPickers(goal: $goal, units: .metric)
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    @Previewable @State var goal = Goal(.gain, weeklyRate: Measurement(value: 1, unit: .pounds))
    Form {
        GoalPickers(goal: $goal, units: .imperial)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
