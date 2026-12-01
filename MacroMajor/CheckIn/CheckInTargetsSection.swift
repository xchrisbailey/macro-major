import Bedrock
import MacroMajorKit
import SwiftUI

/// The proposed Targets next to the current ones, with what limited the calorie change.
struct CheckInTargetsSection: View {
    let proposal: CheckIn.Proposal

    var body: some View {
        Section {
            let current = proposal.currentTargets?.macros
            let proposed = proposal.targets.macros
            TargetChangeRow(
                title: "Calories",
                current: current.map { Text($0.calories.kilocalories, format: .kilocalories) },
                proposed: Text(proposed.calories.kilocalories, format: .kilocalories)
            )
            TargetChangeRow(
                title: "Protein",
                current: current.map { Text($0.protein.grams, format: .grams) },
                proposed: Text(proposed.protein.grams, format: .grams)
            )
            TargetChangeRow(
                title: "Carbs",
                current: current.map { Text($0.carbs.grams, format: .grams) },
                proposed: Text(proposed.carbs.grams, format: .grams)
            )
            TargetChangeRow(
                title: "Fat",
                current: current.map { Text($0.fat.grams, format: .grams) },
                proposed: Text(proposed.fat.grams, format: .grams)
            )
            if proposal.calorieTarget.isRaisedToFloor {
                CalorieFloorNote(calorieTarget: proposal.calorieTarget)
            } else if proposal.isCapped {
                Label {
                    Text("Your Expenditure and Goal give \(proposal.uncappedCalories.kilocalories, format: .kilocalories). Calories move by at most 200 kcal per Check-in, so the rest waits for the next one.")
                        .bedrockType(.callout)
                        .foregroundStyle(Colors.text)
                } icon: {
                    Image(systemName: "gauge.with.dots.needle.33percent")
                        .foregroundStyle(Colors.textMuted)
                }
            }
        } header: {
            Text("Proposed Targets")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            Text("Calories are your new Expenditure plus or minus the energy for your Goal's weekly rate. Protein and the fat floor follow your Trend weight. Accepting sets these Targets from today; declining keeps the ones you have.")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }
}

#Preview("Light") {
    let logbook = Logbook.previewWithCheckIn()
    if case .due(let checkIn) = try? logbook.checkInStatus(), case .proposal(let proposal) = checkIn.outcome {
        Form {
            CheckInTargetsSection(proposal: proposal)
        }
        .scrollContentBackground(.hidden)
        .background(Colors.bg)
        .bedrockFontSet(.katagami)
    }
}

#Preview("Dark") {
    let logbook = Logbook.previewWithCheckIn()
    if case .due(let checkIn) = try? logbook.checkInStatus(), case .proposal(let proposal) = checkIn.outcome {
        Form {
            CheckInTargetsSection(proposal: proposal)
        }
        .scrollContentBackground(.hidden)
        .background(Colors.bg)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
    }
}
