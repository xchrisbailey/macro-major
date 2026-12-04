import Foundation
import GRDB

public enum LogbookError: Error, Hashable, Sendable {
    /// A Quick add needs some calories or Macros, none negative.
    case invalidQuickAdd
    /// Targets need calories above zero and no negative Macros.
    case invalidTargets
    /// The setup calculator needs an age from 13 to 120, a height and weight above zero,
    /// and a weekly rate above zero when losing or gaining.
    case invalidSetupAnswers
    /// Losing or gaining needs a weekly rate above zero.
    case invalidGoal
    /// A Macro split needs no negative values and a fat share under 100%.
    case invalidMacroSplit
    /// Targets can't follow the Goal without an Expenditure, which comes from the setup
    /// calculator.
    case expenditureUnknown
    /// Protein and the fat floor need a Trend weight or a weight from setup.
    case bodyWeightUnknown
    /// A Portion needs a weight above zero.
    case invalidPortion
    /// A Quick add has no Food, so there's no Portion to change.
    case quickAddHasNoPortion
    /// Only a Quick add's calories and Macros are typed in; a Food's come from its Portion.
    case notAQuickAdd
    /// The Log entry was deleted, possibly from another window.
    case logEntryNotFound
    /// A Saved meal needs a name and at least one item, each one something a person could eat.
    case invalidSavedMeal
    /// The Saved meal was deleted, possibly from another window.
    case savedMealNotFound
    /// Check-ins fall on a weekday from 1 (Sunday) to 7 (Saturday).
    case invalidCheckInWeekday
    /// The Check-in, or a later one, was already answered, possibly from another window.
    case checkInAlreadyAnswered
    /// A held Check-in has no Targets to accept.
    case checkInHasNoProposal
}
