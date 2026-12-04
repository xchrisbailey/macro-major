import Foundation
import GRDB
import MacroMajorKit

/// What a build kept and dropped, for the build log.
public struct GenericFoodsBuildReport: Hashable, Sendable {
    public var foods: Int
    public var measures: Int
    /// Foods without calories or one of protein, carbs and fat. Inventing numbers would be worse.
    public var droppedIncomplete: Int
    /// Older, SR Legacy or FNDDS Foods whose name a kept Food already has.
    public var droppedDuplicates: Int
    /// Foods with no Measures of their own that took the Measures of the same-named Food they
    /// replaced.
    public var foodsWithBorrowedMeasures: Int
    /// Foundation Foods with no Measures that took those of their source Food in the reviewed
    /// Foundation Measure sources file.
    public var foodsWithMappedMeasures: Int
    /// Rows of that file whose Foundation Food already has Measures or isn't kept.
    public var unusedMeasureSources: Int
    /// Kept Foundation Foods still without Measures: no sensible source Food was found for them.
    public var foundationFoodsWithoutMeasures: Int
}
