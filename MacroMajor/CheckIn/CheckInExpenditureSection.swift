import Bedrock
import MacroMajorKit
import SwiftUI

/// How the Check-in re-estimated Expenditure, in plain numbers: intake on Logged days, the
/// change in Trend weight, and the blend with the previous estimate (none for a first
/// Check-in without setup).
struct CheckInExpenditureSection: View {
    let proposal: CheckIn.Proposal
    let units: UnitSystem

    var body: some View {
        Section {
            TargetRow(
                title: "Average intake",
                value: Text(proposal.averageIntake.kilocalories, format: .kilocalories)
            )
            TargetRow(
                title: "Logged days",
                value: Text("\(proposal.loggedDays) of \(windowDays)")
            )
            TargetRow(
                title: "Trend weight change",
                value: Text(proposal.trendChange.bodyWeight(in: units), format: .bodyWeightChange)
            )
            TargetRow(
                title: "Estimate from these days",
                value: Text(proposal.estimatedExpenditure.kilocalories, format: .kilocalories)
            )
            TargetChangeRow(
                title: "Expenditure",
                current: proposal.previousExpenditure.map { Text($0.kilocalories, format: .kilocalories) },
                proposed: Text(proposal.expenditure.kilocalories, format: .kilocalories)
            )
        } header: {
            Text("Expenditure")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            Group {
                if let previous = proposal.previousExpenditure {
                    Text("\(Text(estimateSentence)) Your Expenditure moves halfway there from \(previous.kilocalories, format: .kilocalories), so one week can't swing it.")
                } else {
                    Text("\(Text(estimateSentence)) This first estimate becomes your Expenditure; later Check-ins move it halfway toward each new one.")
                }
            }
            .bedrockType(.caption)
            .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }

    private var windowDays: Int { proposal.windowDays }

    private var estimateSentence: LocalizedStringResource {
        "Over the last ^[\(windowDays) day](inflect: true) you ate \(proposal.averageIntake.kilocalories, format: .kilocalories) on an average Logged day, and your Trend weight moved \(proposal.trendChange.bodyWeight(in: units), format: .bodyWeightChange) in ^[\(proposal.trendChangeDays) day](inflect: true). At \(energyPerWeight), that means you burn about \(proposal.estimatedExpenditure.kilocalories, format: .kilocalories) a day."
    }

    /// The rule of thumb behind the estimate, in the user's units.
    private var energyPerWeight: LocalizedStringResource {
        switch units {
        case .metric: "about 7,700 kcal per kg"
        case .imperial: "about 3,500 kcal per lb"
        }
    }
}

#Preview("Light") {
    let logbook = Logbook.previewWithCheckIn()
    if case .due(let checkIn) = try? logbook.checkInStatus(), case .proposal(let proposal) = checkIn.outcome {
        Form {
            CheckInExpenditureSection(proposal: proposal, units: .metric)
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
            CheckInExpenditureSection(proposal: proposal, units: .imperial)
        }
        .scrollContentBackground(.hidden)
        .background(Colors.bg)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
    }
}
