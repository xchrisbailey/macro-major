import Bedrock
import MacroMajorKit
import SwiftUI

/// The setup calculator: a few questions that give a starting Expenditure and Targets.
struct SetupView: View {
    let logbook: Logbook
    /// Offered on first launch to type Targets instead; without it the calculator can
    /// only be cancelled.
    let onSkip: (() -> Void)?

    @State private var draft: SetupDraft
    @State private var macroSplit = MacroSplit.default
    @State private var learnedExpenditure: Double?
    @State private var saveErrorMessage: String?
    @Environment(\.dismiss) private var dismiss

    init(logbook: Logbook, draft: SetupDraft, onSkip: (() -> Void)? = nil) {
        self.logbook = logbook
        self.onSkip = onSkip
        _draft = State(initialValue: draft)
    }

    var body: some View {
        NavigationStack {
            Form {
                UnitsSection(units: $draft.units)

                FormulaSexSection(sex: $draft.sex)
                BodySection(draft: $draft)
                ActivityLevelSection(selection: $draft.activityLevel)

                Section {
                    GoalPickers(goal: $draft.goal, units: draft.units)
                } header: {
                    Text("Goal")
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
                .listRowBackground(Colors.bgSurface)

                StartingTargetsSection(answers: draft.answers, macroSplit: macroSplit, learnedExpenditure: learnedExpenditure)
            }
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
            .navigationTitle("Setup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if onSkip != nil {
                        Button("Skip", systemImage: "forward.end", action: skip)
                    } else {
                        Button("Cancel", systemImage: "xmark", role: .cancel, action: cancel)
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", systemImage: "checkmark", role: .confirm, action: save)
                        .disabled(draft.answers?.isValid != true)
                }
            }
            .alert("Can't save setup", item: $saveErrorMessage) { _ in
            } message: { message in
                Text(message)
            }
            .onChange(of: draft.units) { oldValue, _ in
                unitsChanged(from: oldValue)
            }
            .task { loadSettings() }
        }
    }

    private func skip() {
        onSkip?()
    }

    private func cancel() {
        dismiss()
    }

    private func unitsChanged(from oldUnits: UnitSystem) {
        draft.convertMeasurements(from: oldUnits)
    }

    private func loadSettings() {
        macroSplit = (try? logbook.macroSplit()) ?? .default
        learnedExpenditure = try? logbook.learnedExpenditure()
    }

    private func save() {
        guard let answers = draft.answers else { return }
        do {
            try logbook.completeSetup(answers)
            dismiss()
        } catch LogbookError.invalidSetupAnswers {
            saveErrorMessage = String(localized: "Check your age, height and weight.")
        } catch LogbookError.invalidTargets {
            saveErrorMessage = String(localized: "These answers leave no calories to eat. Try a slower weekly rate.")
        } catch {
            saveErrorMessage = error.localizedDescription
        }
    }
}

#Preview("Light") {
    SetupView(logbook: .preview(withTargets: false, withEntries: false), draft: SetupDraft(units: .metric), onSkip: {})
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let answers = SetupAnswers(
        sex: .female,
        age: 41,
        height: Measurement(value: 66, unit: .inches),
        weight: Measurement(value: 165, unit: .pounds),
        activityLevel: .lightlyActive,
        goal: Goal(.lose, weeklyRate: Measurement(value: 1, unit: .pounds)),
        unitSystem: .imperial
    )
    SetupView(logbook: .preview(), draft: SetupDraft(answers))
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}
