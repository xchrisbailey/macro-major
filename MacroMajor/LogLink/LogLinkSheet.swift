import Bedrock
import MacroMajorKit
import SwiftUI

/// Confirms a Log link before it becomes a Quick add. The user can change the servings,
/// Meal, Day and name, fill in nutrition the link left out, and see the scaled totals
/// that will be logged.
struct LogLinkSheet: View {
    let link: LogLink
    let logbook: Logbook
    /// Called with the Day the entry went to, so Today can show it.
    let onLogged: (Day) -> Void

    @State private var servings: Double?
    @State private var name: String
    @State private var meal: Meal
    @State private var day: Day
    /// Per serving, as typed; a field the link left out starts empty and counts as zero.
    @State private var macros: QuickAddDraft
    @State private var fiber: Double?
    @State private var sugar: Double?
    @State private var sodium: Double?
    @State private var saturatedFat: Double?
    /// Whether the name still follows the servings, until the user writes their own.
    @State private var nameFollowsServings = true
    @State private var saveErrorMessage: String?
    @Environment(\.dismiss) private var dismiss

    init(link: LogLink, logbook: Logbook, onLogged: @escaping (Day) -> Void) {
        self.link = link
        self.logbook = logbook
        self.onLogged = onLogged
        _servings = State(initialValue: link.servings)
        _name = State(initialValue: link.defaultEntryName ?? "")
        _meal = State(initialValue: link.meal ?? .suggested(at: .now, calendar: logbook.calendar))
        _day = State(initialValue: link.day ?? logbook.today)
        var macros = QuickAddDraft(link.nutrition.macros)
        // A Macro the link didn't carry stays empty, so its field can say it was missing.
        if !link.givenNutrients.contains(.calories) { macros.calories = nil }
        if !link.givenNutrients.contains(.protein) { macros.protein = nil }
        if !link.givenNutrients.contains(.carbs) { macros.carbs = nil }
        if !link.givenNutrients.contains(.fat) { macros.fat = nil }
        _macros = State(initialValue: macros)
        _fiber = State(initialValue: link.nutrition.fiber)
        _sugar = State(initialValue: link.nutrition.sugar)
        _sodium = State(initialValue: link.nutrition.sodium)
        _saturatedFat = State(initialValue: link.nutrition.saturatedFat)
    }

    private var hasMissingMacros: Bool {
        [LogLink.Nutrient.calories, .protein, .carbs, .fat].contains { !link.givenNutrients.contains($0) }
    }

    private var total: Nutrition {
        Nutrition(macros: macros.macros, fiber: fiber, sugar: sugar, sodium: sodium, saturatedFat: saturatedFat)
            .scaled(by: validServings ?? 0)
    }

    private var validServings: Double? {
        guard let servings, servings.isFinite, servings > 0 else { return nil }
        return servings
    }

    var body: some View {
        NavigationStack {
            Form {
                if link.source != nil || link.estimated {
                    Section {
                        if let source = link.source {
                            Label("From \(source)", systemImage: "square.and.arrow.down")
                                .bedrockType(.callout)
                                .foregroundStyle(Colors.textMuted)
                                .listRowBackground(Colors.bgSurface)
                        }
                        if link.estimated {
                            // Info, not warning: an estimate is a confidence note, not a fault.
                            Label("The sending app estimated these numbers", systemImage: "sparkles")
                                .bedrockType(.callout)
                                .foregroundStyle(Colors.infoText)
                                .listRowBackground(Colors.infoSubtle)
                        }
                    }
                }

                Section {
                    Picker("Meal", selection: $meal) {
                        ForEach(Meal.allCases) { meal in
                            Text(meal.title).tag(meal)
                        }
                    }
                    LabeledContent("Day") {
                        DayDatePicker(day: $day, calendar: logbook.calendar)
                    }
                }
                .listRowBackground(Colors.bgSurface)

                Section {
                    ServingsField(servings: $servings)
                    TextField("Name (optional)", text: $name)
                        .textInputAutocapitalization(.sentences)
                } header: {
                    Text("Servings and name")
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                } footer: {
                    if servings != nil, validServings == nil {
                        Text("Enter servings above zero.")
                            .bedrockType(.caption)
                            .foregroundStyle(Colors.dangerText)
                    }
                }
                .listRowBackground(Colors.bgSurface)

                Section {
                    NutrientField(
                        title: "Calories",
                        unit: "kcal",
                        value: $macros.calories,
                        isMissing: isMissing(.calories, value: macros.calories)
                    )
                    NutrientField(
                        title: "Protein",
                        unit: "g",
                        value: $macros.protein,
                        isMissing: isMissing(.protein, value: macros.protein)
                    )
                    NutrientField(
                        title: "Carbs",
                        unit: "g",
                        value: $macros.carbs,
                        isMissing: isMissing(.carbs, value: macros.carbs)
                    )
                    NutrientField(
                        title: "Fat",
                        unit: "g",
                        value: $macros.fat,
                        isMissing: isMissing(.fat, value: macros.fat)
                    )
                } header: {
                    Text("Per serving")
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                } footer: {
                    if hasMissingMacros {
                        Text("Macros the link didn't include count as zero unless you add them.")
                            .bedrockType(.caption)
                            .foregroundStyle(Colors.textMuted)
                    }
                }
                .listRowBackground(Colors.bgSurface)

                Section {
                    NutrientField(title: "Fiber", unit: "g", value: $fiber, prompt: Text("Optional"))
                    NutrientField(title: "Sugar", unit: "g", value: $sugar, prompt: Text("Optional"))
                    NutrientField(title: "Saturated fat", unit: "g", value: $saturatedFat, prompt: Text("Optional"))
                    NutrientField(title: "Sodium", unit: "mg", value: $sodium, prompt: Text("Optional"))
                } header: {
                    Text("More nutrients")
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
                .listRowBackground(Colors.bgSurface)

                LogLinkTotalSection(nutrition: total)
            }
            .bedrockType(.body)
            .scrollContentBackground(.hidden)
            .background(Colors.bg)
            .navigationTitle("Log meal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add", systemImage: "checkmark", role: .confirm, action: add)
                        .disabled(validServings == nil || !total.hasSomeNutrition)
                }
            }
            .alert("Can't add this", item: $saveErrorMessage) { _ in
            } message: { message in
                Text(message)
            }
            .onChange(of: servings) { _, newServings in
                guard nameFollowsServings, let newServings, newServings > 0 else { return }
                name = link.entryName(for: newServings) ?? ""
            }
            .onChange(of: name) { _, newName in
                // Typing the default name back by hand resumes following the servings.
                nameFollowsServings = newName == (validServings.flatMap { link.entryName(for: $0) } ?? "")
            }
        }
    }

    /// A Macro the link left out and the user hasn't typed yet, so the sheet points it out
    /// for review; it stops being missing as soon as the field has a number.
    private func isMissing(_ nutrient: LogLink.Nutrient, value: Double?) -> Bool {
        value == nil && !link.givenNutrients.contains(nutrient)
    }

    private func add() {
        guard let servings = validServings else {
            saveErrorMessage = String(localized: "Enter servings above zero.")
            return
        }
        let total = Nutrition(macros: macros.macros, fiber: fiber, sugar: sugar, sodium: sodium, saturatedFat: saturatedFat)
            .scaled(by: servings)
        do {
            try logbook.quickAdd(
                total.macros,
                name: name,
                to: meal,
                on: day,
                fiber: total.fiber,
                sugar: total.sugar,
                sodium: total.sodium,
                saturatedFat: total.saturatedFat
            )
            onLogged(day)
            dismiss()
        } catch LogbookError.invalidQuickAdd {
            saveErrorMessage = String(localized: "Enter calories, Macros or nutrients of zero or more.")
        } catch {
            saveErrorMessage = error.localizedDescription
        }
    }
}

#Preview("Light") {
    let logbook = Logbook.preview()
    LogLinkSheet(link: .previewShakshuka, logbook: logbook, onLogged: { _ in })
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    LogLinkSheet(link: .previewShakshuka, logbook: logbook, onLogged: { _ in })
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}

#Preview("Partial link, Light") {
    let logbook = Logbook.preview()
    LogLinkSheet(link: .previewPartialLink, logbook: logbook, onLogged: { _ in })
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
}

#Preview("Partial link, Dark") {
    let logbook = Logbook.preview()
    LogLinkSheet(link: .previewPartialLink, logbook: logbook, onLogged: { _ in })
        .tint(Colors.primary)
        .bedrockFontSet(.katagami)
        .preferredColorScheme(.dark)
}
