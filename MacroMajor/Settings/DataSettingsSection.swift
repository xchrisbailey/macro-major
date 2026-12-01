import Bedrock
import MacroMajorKit
import SwiftUI

/// Exports the log and Weigh-ins as CSV, and opens the data sources' credits.
struct DataSettingsSection: View {
    let logbook: Logbook

    var body: some View {
        Section {
            ShareLink(items: ExportFile.all(from: logbook)) { file in
                SharePreview(file.title)
            } label: {
                Label("Export Log and Weigh-ins", systemImage: "square.and.arrow.up")
            }
            NavigationLink(value: AttributionRoute.sources) {
                Label("Sources and Licenses", systemImage: "info.circle")
            }
        } header: {
            Text("Your data")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            Text("Exports two CSV files: every Log entry with its Food source, Portion and nutrition, and every Weigh-in.")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
    }
}

#Preview("Light") {
    NavigationStack {
        Form {
            DataSettingsSection(logbook: .preview())
        }
        .attributionDestinations()
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    NavigationStack {
        Form {
            DataSettingsSection(logbook: .preview())
        }
        .attributionDestinations()
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
