import Foundation
import FoundationModels
import MacroMajorKit

/// Text log's parser on Apple's on-device language model. It only splits a sentence into
/// items; every number the user sees comes from the matched Food (ADR 0004).
nonisolated struct OnDeviceTextLogParser: TextLogParser {
    private static let instructions = """
        Split the user's sentence about what they ate into separate foods and drinks. \
        For each one, give its name, quantity, unit and preparation exactly as the user wrote them. \
        Never estimate calories or nutrition.
        """

    /// Loads the model ahead of the first request, so the user's first sentence answers sooner.
    static func prewarm() {
        LanguageModelSession(instructions: instructions).prewarm()
    }

    func items(in text: String) async throws -> [TextLogItem] {
        // A fresh session per sentence, so an earlier sentence never leaks into this one.
        let session = LanguageModelSession(instructions: Self.instructions)
        let response = try await session.respond(
            to: text,
            generating: ParsedFoods.self,
            options: GenerationOptions(samplingMode: .greedy)
        )
        return response.content.foods.compactMap { food in
            let name = food.name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty else { return nil }
            // The model sometimes repeats the name ("toast") as the preparation.
            let preparation = food.preparation.trimmingCharacters(in: .whitespacesAndNewlines)
            let repeatsName = name.localizedStandardContains(preparation)
            // "count" is the model's way of saying a plain count, as in "2 eggs".
            let unit = food.unit.trimmingCharacters(in: .whitespacesAndNewlines)
            let isPlainCount = unit.caseInsensitiveCompare("count") == .orderedSame
            return TextLogItem(
                name: name,
                quantity: food.quantity,
                unit: isPlainCount ? "" : unit,
                preparation: repeatsName ? "" : preparation,
                meal: Meal(rawValue: food.meal)
            )
        }
    }
}
