import MacroMajorKit

/// How a "Search more" request on Open Food Facts is going.
enum SearchMorePhase: Equatable {
    case searching
    /// Open Food Facts answered; an empty list means it has nothing for the query.
    case found([Food])
    /// Open Food Facts couldn't be asked, including being told to slow down.
    case failed(SearchMoreFailure)
}
