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
        _macros = State(initialValue: QuickAddDraft(link))
        _fiber = State(initialValue: link.nutrition.fiber)
        _sugar = State(initialValue: link.nutrition.sugar)
        _sodium = State(initialValue: link.nutrition.sodium)
        _saturatedFat = State(initialValue: link.nutrition.saturatedFat)
    }

    /// The Macros the link left out, whose fields point that out until they have a number.
    private var missingMacros: Set<LogLink.Nutrient> {
        Set(LogLink.Nutrient.macros).subtracting(link.givenNutrients)
    }

    /// What the sheet says when the servings are zero, empty or not a number.
    private static let servingsError: LocalizedStringResource = "Enter servings above zero."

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
                        Text(Self.servingsError)
                            .bedrockType(.caption)
                            .foregroundStyle(Colors.dangerText)
                    }
                }
                .listRowBackground(Colors.bgSurface)

                Section {
                    MacroFields(draft: $macros, missingNutrients: missingMacros)
                } header: {
                    HStack(spacing: Space.s2) {
                        Text("Per serving")
                            .bedrockType(.caption)
                            .foregroundStyle(Colors.textMuted)
                        if link.estimated {
                            // Info, not warning: an estimate is a confidence note, not a fault.
                            Text("Estimate")
                                .bedrockType(.caption)
                                .foregroundStyle(Colors.infoText)
                                .padding(.horizontal, Space.s2)
                                .padding(.vertical, Space.s1)
                                .background(Colors.infoSubtle, in: Capsule())
                                .accessibilityLabel(Text("Estimated by the sending app"))
                        }
                    }
                } footer: {
                    if !missingMacros.isEmpty {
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
            .navigationTitle("Quick add")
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

    private func add() {
        guard let servings = validServings else {
            saveErrorMessage = String(localized: Self.servingsError)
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
