import Bedrock
import MacroMajorKit
import SwiftUI

/// Where the user stands with Check-ins, in a sentence or two, with a way into a due one.
struct CheckInStatusSummary: View {
    let status: CheckInStatus
    let today: Day
    let calendar: Calendar
    let onOpen: (CheckIn) -> Void

    var body: some View {
        // One container whichever branch runs, so the card keeps a stable shape.
        VStack(alignment: .leading, spacing: Space.s3) {
            switch status {
            case .notStarted:
                message("Check-ins start two weeks after you run the setup calculator in Settings or log your first food.")
            case .waiting(let first):
                message("First Check-in: \(title(of: first)). It waits for 14 days of data so early noise doesn't move your Targets.")
            case .due(let checkIn):
                message(dueMessage(for: checkIn))
                Button("Review Check-in", systemImage: "chart.line.text.clipboard") {
                    onOpen(checkIn)
                }
                .buttonStyle(.borderedProminent)
            case .upToDate(let last, let next):
                message(lastMessage(for: last))
                Text("Next Check-in: \(title(of: next))")
                    .bedrockType(.callout)
                    .foregroundStyle(Colors.textMuted)
            }
        }
    }

    private func message(_ text: LocalizedStringResource) -> some View {
        Text(text)
            .bedrockType(.body)
            .foregroundStyle(Colors.text)
    }

    private func title(of day: Day) -> String {
        day.title(relativeTo: today, calendar: calendar)
    }

    private func dueMessage(for checkIn: CheckIn) -> LocalizedStringResource {
        switch checkIn.outcome {
        case .proposal(let proposal):
            "Your Check-in is ready: Expenditure \(proposal.expenditure.kilocalories, format: .kilocalories), proposed calories \(proposal.targets.macros.calories.kilocalories, format: .kilocalories)."
        case .held:
            "Your Check-in is ready, but there wasn't enough data this week to move your Targets."
        }
    }

    private func lastMessage(for last: CheckInRecord) -> LocalizedStringResource {
        let answered = title(of: last.answeredOn)
        switch last.decision {
        case .accepted:
            let calories = last.proposedTargets?.macros.calories ?? 0
            return "\(answered): accepted, with Expenditure \((last.expenditure ?? 0).kilocalories, format: .kilocalories) and calories \(calories.kilocalories, format: .kilocalories)."
        case .declined:
            return "\(answered): declined, so Targets were kept. Expenditure is now \((last.expenditure ?? 0).kilocalories, format: .kilocalories)."
        case .held:
            return "\(answered): too little data, so Targets were kept."
        }
    }
}

#Preview("Light") {
    let logbook = Logbook.previewWithCheckIn()
    List {
        if let status = try? logbook.checkInStatus() {
            CheckInStatusSummary(status: status, today: logbook.today, calendar: logbook.calendar, onOpen: { _ in })
        }
        CheckInStatusSummary(
            status: .upToDate(
                last: CheckInRecord(
                    day: logbook.today,
                    decision: .accepted,
                    answeredOn: logbook.today,
                    expenditure: 2610,
                    proposedTargets: Targets(calories: 2060, protein: 166, carbs: 208, fat: 57)
                ),
                next: logbook.today.adding(days: 7, calendar: logbook.calendar)
            ),
            today: logbook.today,
            calendar: logbook.calendar,
            onOpen: { _ in }
        )
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    List {
        CheckInStatusSummary(
            status: .waiting(until: logbook.today.adding(days: 9, calendar: logbook.calendar)),
            today: logbook.today,
            calendar: logbook.calendar,
            onOpen: { _ in }
        )
        CheckInStatusSummary(status: .notStarted, today: logbook.today, calendar: logbook.calendar, onOpen: { _ in })
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
