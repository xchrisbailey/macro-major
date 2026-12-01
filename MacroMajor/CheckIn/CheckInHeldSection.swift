import Bedrock
import MacroMajorKit
import SwiftUI

/// Why a Check-in kept the Targets: too few Logged days or Weigh-ins in the past week.
struct CheckInHeldSection: View {
    let reasons: [CheckIn.HoldReason]

    var body: some View {
        Section {
            ForEach(reasons, id: \.self) { reason in
                Label {
                    Text(reason.message)
                        .bedrockType(.body)
                        .foregroundStyle(Colors.text)
                } icon: {
                    Image(systemName: reason.systemImage)
                        .foregroundStyle(Colors.warningText)
                }
            }
        } header: {
            Text("Targets kept")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            Text("There wasn't enough data in the past 7 days to move your Targets, so they stay as they are until the next Check-in. A fasting day counts once you mark it complete.")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }
}

extension CheckIn.HoldReason {
    var message: LocalizedStringResource {
        switch self {
        case .tooFewLoggedDays(let count):
            "^[\(count) Logged day](inflect: true) in the past 7. A Check-in needs \(CheckIn.minimumLoggedDays)."
        case .tooFewWeighIns(let count):
            "Weigh-ins on ^[\(count) day](inflect: true) in the past 7. A Check-in needs \(CheckIn.minimumWeighInDays)."
        }
    }

    var systemImage: String {
        switch self {
        case .tooFewLoggedDays: "fork.knife"
        case .tooFewWeighIns: "scalemass"
        }
    }
}

#Preview("Light") {
    Form {
        CheckInHeldSection(reasons: [.tooFewLoggedDays(3), .tooFewWeighIns(1)])
    }
    .scrollContentBackground(.hidden)
    .background(Colors.bg)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    Form {
        CheckInHeldSection(reasons: [.tooFewWeighIns(2)])
    }
    .scrollContentBackground(.hidden)
    .background(Colors.bg)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
