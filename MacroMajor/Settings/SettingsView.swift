import Bedrock
import MacroMajorKit
import OSLog
import SwiftUI

/// Goal, Macro split, units, the setup calculator, and exporting and crediting the data.
struct SettingsView: View {
    let logbook: Logbook

    @State private var expenditure: Double?
    @State private var goal = Goal.maintain
    /// The Goal as last saved; changes to `goal` that differ from it are saved.
    @State private var savedGoal: Goal?
    @State private var calorieTarget: CalorieTarget?
    @State private var macroSplit = MacroSplit.default
    @State private var lastSetup: SetupAnswers?
    @State private var setupDay: Day?
    @State private var storedUnits: UnitSystem?
    @State private var units = UnitSystem.metric
    @State private var setupDraft: SetupDraft?
    @State private var checkInWeekday: Int?
    /// The weekday as last saved; picks that differ from it are saved.
    @State private var savedCheckInWeekday: Int?
    @State private var errorMessage: String?
    @State private var path = NavigationPath()
    #if DEBUG
    /// Settings appears again on the way back from a pushed screen; debug options run once.
    @State private var hasRunDebugOptions = false
    #endif
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @Environment(\.health) private var health
    @Environment(\.reminders) private var reminders

    var body: some View {
        NavigationStack(path: $path) {
            Form {
                GoalSettingsSection(goal: $goal, expenditure: expenditure, calorieTarget: calorieTarget, units: units)

                CheckInSettingsSection(logbook: logbook, weekday: $checkInWeekday)

                if let reminders {
                    ReminderSettingsSection(
                        logbook: logbook,
                        reminders: reminders,
                        checkInWeekday: checkInWeekday,
                        errorMessage: $errorMessage
                    )
                }

                Section {
                    NavigationLink(value: SettingsDestination.macroSplit) {
                        MacroSplitRow(macroSplit: macroSplit, units: units)
                    }
                }
                .listRowBackground(Colors.bgSurface)

                UnitsSection(units: $units)

                if let health {
                    HealthSettingsSection(logbook: logbook, health: health, errorMessage: $errorMessage)
                }

                SetupSettingsSection(
                    lastSetup: lastSetup,
                    setupDate: setupDay?.startDate(in: logbook.calendar),
                    units: units,
                    onRunSetup: runSetup
                )

                DataSettingsSection(logbook: logbook)
            }
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: SettingsDestination.self) { destination in
                switch destination {
                case .macroSplit:
                    MacroSplitForm(logbook: logbook, macroSplit: macroSplit, units: units)
                }
            }
            .attributionDestinations()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark", action: close)
                }
            }
            .sheet(item: $setupDraft, onDismiss: load) { draft in
                SetupView(logbook: logbook, draft: draft)
            }
            .alert("Something went wrong", item: $errorMessage) { _ in
            } message: { message in
                Text(message)
            }
            .onAppear(perform: load)
            .onChange(of: goal) { _, newValue in
                saveGoal(newValue)
            }
            .onChange(of: units) { _, newValue in
                saveUnits(newValue)
            }
            .onChange(of: checkInWeekday) { _, newValue in
                saveCheckInWeekday(newValue)
            }
            .task { await observeUnits() }
            #if DEBUG
            .onAppear(perform: runDebugOptions)
            #endif
        }
    }

    #if DEBUG
    private func runDebugOptions() {
        guard !hasRunDebugOptions else { return }
        hasRunDebugOptions = true
        if DebugLaunchOptions.opensAttribution, path.isEmpty {
            path.append(AttributionRoute.sources)
        }
        if DebugLaunchOptions.writesExport {
            for file in ExportFile.all(from: logbook) {
                do {
                    let url = try file.write()
                    Logger.export.info("Wrote \(url.path(), privacy: .public)")
                } catch {
                    Logger.export.error("Export failed: \(error.localizedDescription, privacy: .public)")
                }
            }
        }
    }
    #endif

    private func close() {
        dismiss()
    }

    /// Reads the settings again; runs on appear, so it also picks up a Macro split saved
    /// on the pushed form or a setup that just finished.
    private func load() {
        do {
            expenditure = try logbook.expenditure()
            let stored = try logbook.goal()
            savedGoal = stored
            goal = stored ?? .maintain
            calorieTarget = try logbook.calorieTarget(for: goal)
            macroSplit = try logbook.macroSplit()
            lastSetup = try logbook.lastSetupAnswers()
            setupDay = try logbook.setupDay()
            savedCheckInWeekday = try logbook.checkInWeekday()
            checkInWeekday = savedCheckInWeekday
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Saves a Goal the user picked, which sets Targets from today straight away. Values
    /// loaded from the database, and a lose or gain still waiting for its rate, are skipped.
    private func saveGoal(_ newValue: Goal) {
        guard expenditure != nil, newValue != savedGoal, newValue.direction == .maintain || newValue.weeklyRate.value > 0 else { return }
        do {
            try logbook.setGoal(newValue)
            savedGoal = newValue
            calorieTarget = try logbook.calorieTarget(for: newValue)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Saves a weekday the user picked; the value loaded on appear isn't saved again.
    private func saveCheckInWeekday(_ newValue: Int?) {
        guard let newValue, newValue != savedCheckInWeekday else { return }
        do {
            try logbook.setCheckInWeekday(newValue)
            savedCheckInWeekday = newValue
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Saves a units choice the user made; a locale default loaded on appear isn't stored.
    private func saveUnits(_ newValue: UnitSystem) {
        guard newValue != (storedUnits ?? UnitSystem(locale: locale)) else { return }
        do {
            try logbook.setUnitSystem(newValue)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func observeUnits() async {
        do {
            for try await stored in logbook.unitSystemUpdates() {
                storedUnits = stored
                units = stored ?? UnitSystem(locale: locale)
            }
        } catch is CancellationError {
            // The view went away.
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Starts the calculator from the last answers, with today's Trend weight in place of
    /// the weight typed back then.
    private func runSetup() {
        guard var answers = lastSetup else {
            setupDraft = SetupDraft(units: units)
            return
        }
        answers.unitSystem = units
        if let trendWeight = try? logbook.weightHistory().trendWeight(on: logbook.today) {
            answers.weight = trendWeight
        }
        setupDraft = SetupDraft(answers)
    }
}

#Preview("Light") {
    let logbook = Logbook.preview(withTargets: false)
    let _ = try? logbook.completeSetup(
        SetupAnswers(
            sex: .male,
            age: 30,
            height: Measurement(value: 180, unit: .centimeters),
            weight: Measurement(value: 80, unit: .kilograms),
            activityLevel: .moderatelyActive,
            goal: Goal(.lose, weeklyRate: Measurement(value: 0.5, unit: .kilograms)),
            unitSystem: .metric
        )
    )
    SettingsView(logbook: logbook)
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    SettingsView(logbook: .preview())
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}
