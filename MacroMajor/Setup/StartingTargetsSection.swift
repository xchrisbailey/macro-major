import Bedrock
import MacroMajorKit
import SwiftUI

/// The starting Expenditure and Targets the answers give, updated as the user types.
struct StartingTargetsSection: View {
    let answers: SetupAnswers?
    let macroSplit: MacroSplit

    var body: some View {
        Section {
            if let answers, answers.isValid {
                let targets = answers.startingTargets(macroSplit: macroSplit)
                TargetRow(title: "Expenditure", value: Text(answers.startingExpenditure.kilocalories, format: .kilocalories))
                TargetRow(title: "Calories", value: Text(targets.macros.calories.kilocalories, format: .kilocalories))
                TargetRow(title: "Protein", value: Text(targets.macros.protein.grams, format: .grams))
                TargetRow(title: "Carbs", value: Text(targets.macros.carbs.grams, format: .grams))
                TargetRow(title: "Fat", value: Text(targets.macros.fat.grams, format: .grams))
                if answers.startingCalorieTarget.isRaisedToFloor {
                    CalorieFloorNote(calorieTarget: answers.startingCalorieTarget)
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
            Text("Expenditure is the Mifflin-St Jeor estimate times your activity level. Calories add or take away the energy for your Goal's weekly rate, and you can edit everything later.")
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
        StartingTargetsSection(answers: nil, macroSplit: .default)
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
