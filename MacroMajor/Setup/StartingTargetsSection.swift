import Bedrock
import MacroMajorKit
import SwiftUI

/// The starting Expenditure and Targets the answers give, updated as the user types. Once
/// Check-ins have learned the Expenditure, setup keeps it, so that's what's shown.
struct StartingTargetsSection: View {
    let answers: SetupAnswers?
    let macroSplit: MacroSplit
    /// The Expenditure Check-ins worked out, or `nil` before any has.
    var learnedExpenditure: Double?

    var body: some View {
        Section {
            if let answers, answers.isValid {
                let expenditure = learnedExpenditure ?? answers.startingExpenditure
                let calorieTarget = CalorieTarget(
                    proposed: expenditure + answers.goal.dailyEnergyChange,
                    restingEnergy: answers.restingEnergy
                )
                let targets = macroSplit.targets(calories: calorieTarget.calories, bodyWeight: answers.weight)
                TargetRow(title: "Expenditure", value: Text(expenditure.kilocalories, format: .kilocalories))
                TargetRow(title: "Calories", value: Text(targets.macros.calories.kilocalories, format: .kilocalories))
                TargetRow(title: "Protein", value: Text(targets.macros.protein.grams, format: .grams))
                TargetRow(title: "Carbs", value: Text(targets.macros.carbs.grams, format: .grams))
                TargetRow(title: "Fat", value: Text(targets.macros.fat.grams, format: .grams))
                if calorieTarget.isRaisedToFloor {
                    CalorieFloorNote(calorieTarget: calorieTarget)
                }
            } else {
                Text(hint)
                    .bedrockType(.body)
                    .foregroundStyle(Colors.textMuted)
            }
        } header: {
            Text("Starting Targets")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            Group {
                if learnedExpenditure == nil {
                    Text("Expenditure is the Mifflin-St Jeor estimate times your activity level. Calories add or take away the energy for your Goal's weekly rate, and you can edit everything later.")
                } else {
                    Text("Your Check-ins have worked out your Expenditure from what you ate and weighed, so setup keeps it and updates only your profile and Goal. Calories add or take away the energy for your Goal's weekly rate.")
                }
            }
            .bedrockType(.caption)
            .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }

    private var hint: LocalizedStringResource {
        answers == nil
            ? "Answer every question to see your starting Targets."
            : "Setup works for ages 13 to 120, with a height and weight above zero."
    }
}

#Preview("Light") {
    Form {
        StartingTargetsSection(
            answers: SetupAnswers(
                sex: .male,
                age: 30,
                height: Measurement(value: 180, unit: .centimeters),
                weight: Measurement(value: 80, unit: .kilograms),
                activityLevel: .moderatelyActive,
                goal: Goal(.lose, weeklyRate: Measurement(value: 0.5, unit: .kilograms)),
                unitSystem: .metric
            ),
            macroSplit: .default
        )
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    Form {
        StartingTargetsSection(
            answers: SetupAnswers(
                sex: .female,
                age: 41,
                height: Measurement(value: 168, unit: .centimeters),
                weight: Measurement(value: 75, unit: .kilograms),
                activityLevel: .lightlyActive,
                goal: .maintain,
                unitSystem: .metric
            ),
            macroSplit: .default,
            learnedExpenditure: 2150
        )
        StartingTargetsSection(answers: nil, macroSplit: .default)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
