import Foundation
import MacroMajorKit

/// One attempt to read a sentence; it holds the text and meal as they were when Find Foods was
/// tapped, so an edit afterwards can't change what gets read.
struct ReadRequest: Equatable {
    let id = UUID()
    let sentence: String
    let meal: Meal
}
