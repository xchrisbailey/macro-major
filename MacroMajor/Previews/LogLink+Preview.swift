import Foundation
import MacroMajorKit

extension LogLink {
    /// A link as Cauldron would send one, for previews and simulator checks.
    static var previewShakshuka: LogLink {
        do {
            return try LogLink(
                url: .validated(
                    "macromajor://log?name=Shakshuka&calories=320&protein=18&carbs=24&fat=17"
                        + "&fiber=5&sugar=9&sodium=610&saturatedFat=3.5&servings=1.5&meal=lunch"
                        + "&source=Cauldron&estimated=true"
                )
            )
        } catch {
            fatalError("Couldn't build the preview Log link: \(error)")
        }
    }

    /// A link with only some of its Macros, for previews of missing-value handling.
    static var previewPartialLink: LogLink {
        do {
            return try LogLink(
                url: .validated("macromajor://log?name=Leftovers&calories=420&fat=22&servings=2")
            )
        } catch {
            fatalError("Couldn't build the preview Log link: \(error)")
        }
    }
}
