import Bedrock
import MacroMajorKit
import SwiftUI

/// Turns Apple Health sync on or off. Health asks for permission the first time it's
/// turned on.
struct HealthSettingsSection: View {
    let logbook: Logbook
    let health: HealthConnection
    @Binding var errorMessage: String?

    @State private var isOn = false
    /// Whether sync is on as stored; a toggle that differs from it is the user's change.
    @State private var storedIsOn = false
    @State private var isTurningOn = false
    @State private var isWritingDenied = false

    var body: some View {
        Section {
            Toggle("Sync with Apple Health", isOn: $isOn)
                .bedrockType(.body)
                .disabled(isTurningOn)
            if isOn, isWritingDenied {
                HealthWritingDeniedNote()
            }
        } header: {
            Text("Apple Health")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        } footer: {
            Text("Writes each Log entry and Weigh-in to Health, and reads in Weigh-ins from other apps, such as a smart scale's.")
                .bedrockType(.caption)
                .foregroundStyle(Colors.textMuted)
        }
        .listRowBackground(Colors.bgSurface)
        .onChange(of: isOn) { _, newValue in
            setSync(newValue)
        }
        .task { await observeSync() }
    }

    private func setSync(_ newValue: Bool) {
        guard newValue != storedIsOn else { return }
        if newValue {
            isTurningOn = true
            Task { await turnOn() }
        } else {
            do {
                try health.sync.turnOff()
            } catch {
                isOn = storedIsOn
                errorMessage = error.localizedDescription
            }
        }
    }

    /// Asks Health for permission, then writes the existing log and reads Weigh-ins.
    private func turnOn() async {
        defer { isTurningOn = false }
        do {
            try await health.sync.turnOn()
            isWritingDenied = await health.store.isWritingDenied()
        } catch {
            isOn = storedIsOn
            errorMessage = error.localizedDescription
            return
        }
        await health.syncInBackground()
    }

    private func observeSync() async {
        do {
            for try await stored in logbook.healthSyncOnUpdates() {
                storedIsOn = stored
                isOn = stored
                isWritingDenied = await health.store.isWritingDenied()
            }
        } catch is CancellationError {
            // The view went away.
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview("Light") {
    @Previewable @State var errorMessage: String?
    let logbook = Logbook.preview()
    Form {
        if let health = HealthConnection(logbook: logbook) {
            HealthSettingsSection(logbook: logbook, health: health, errorMessage: $errorMessage)
        }
    }
    .scrollContentBackground(.hidden)
    .background(Colors.bg)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    @Previewable @State var errorMessage: String?
    let logbook = Logbook.preview()
    Form {
        if let health = HealthConnection(logbook: logbook) {
            HealthSettingsSection(logbook: logbook, health: health, errorMessage: $errorMessage)
        }
    }
    .scrollContentBackground(.hidden)
    .background(Colors.bg)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
