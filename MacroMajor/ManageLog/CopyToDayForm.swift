import Bedrock
import MacroMajorKit
import SwiftUI

/// Picks the Day (and, for a Meal, which Meal) to copy Log entries onto, then copies them.
struct CopyToDayForm: View {
    let logbook: Logbook
    let source: CopySource
    let entryCount: Int
    let onCopied: (Day) -> Void

    @State private var targetDate: Date
    @State private var targetMeal: Meal
    @State private var copyErrorMessage: String?
    @Environment(\.dismiss) private var dismiss

    init(logbook: Logbook, source: CopySource, entryCount: Int, onCopied: @escaping (Day) -> Void) {
        self.logbook = logbook
        self.source = source
        self.entryCount = entryCount
        self.onCopied = onCopied
        // Copying usually repeats a past Day today; from today, it usually plans tomorrow.
        let today = logbook.today
        let target = source.day == today ? today.adding(days: 1, calendar: logbook.calendar) : today
        _targetDate = State(initialValue: target.startDate(in: logbook.calendar))
        if case .meal(let meal, _) = source {
            _targetMeal = State(initialValue: meal)
        } else {
            _targetMeal = State(initialValue: .breakfast)
        }
    }

    private var title: LocalizedStringResource {
        switch source {
        case .meal(let meal, _): "Copy \(meal.title)"
        case .day: "Copy Day"
        }
    }

    private var sourceDate: Date { source.day.startDate(in: logbook.calendar) }

    private var targetDay: Day { Day(targetDate, calendar: logbook.calendar) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("To", selection: $targetDate, displayedComponents: .date)
                        .datePickerStyle(.graphical)
                        .bedrockType(.body)
                    if case .meal = source {
                        Picker("Meal", selection: $targetMeal) {
                            ForEach(Meal.allCases) { meal in
                                Text(meal.title).tag(meal)
                            }
                        }
                        .bedrockType(.body)
                    }
                } footer: {
                    Text("^[\(entryCount) Log entry](inflect: true) from \(sourceDate, format: .dateTime.weekday(.wide).month(.wide).day()).")
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
                .listRowBackground(Colors.bgSurface)
            }
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark", role: .cancel, action: cancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Copy", systemImage: "checkmark", role: .confirm, action: copy)
                        .disabled(entryCount == 0)
                }
            }
            .alert("Can't copy", item: $copyErrorMessage) { _ in
            } message: { message in
                Text(message)
            }
        }
    }

    private func cancel() {
        dismiss()
    }

    private func copy() {
        let targetDay = targetDay
        do {
            switch source {
            case .meal(let meal, let day):
                try logbook.copyMeal(meal, from: day, to: targetDay, meal: targetMeal)
            case .day(let day):
                try logbook.copyDay(day, to: targetDay)
            }
            onCopied(targetDay)
            dismiss()
        } catch {
            copyErrorMessage = error.localizedDescription
        }
    }
}

#Preview("Light") {
    let logbook = Logbook.preview()
    CopyToDayForm(logbook: logbook, source: .meal(.lunch, logbook.today), entryCount: 2, onCopied: { _ in })
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    CopyToDayForm(logbook: logbook, source: .day(logbook.today.adding(days: -1, calendar: logbook.calendar)), entryCount: 4, onCopied: { _ in })
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}
