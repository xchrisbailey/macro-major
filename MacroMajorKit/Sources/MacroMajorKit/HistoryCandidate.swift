import GRDB

/// One Food in the history group, before ranking.
struct HistoryCandidate {
    enum Match {
        /// A Food from the user database, as it is now.
        case current(Food)
        /// A Food known from the Log entries made with it.
        case logged(HistoryRow)
    }

    var name: String
    var uses: Int
    var match: Match

    var genericID: Int64? {
        if case .logged(let row) = match { row.genericID } else { nil }
    }

    var loggedReference: FoodReference? {
        if case .logged(let row) = match { row.reference } else { nil }
    }
}
