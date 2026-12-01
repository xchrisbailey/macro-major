import FoundationModels

/// What the on-device model fills in for a Text log sentence. There's deliberately no field for
/// calories or Macros (ADR 0004): the model only splits the sentence.
@Generable(description: "The separate foods in one sentence about what someone ate")
nonisolated struct ParsedFoods {
    @Guide(description: "Each food or drink mentioned, in the order written", .maximumCount(20))
    var foods: [ParsedFood]
}
