import Foundation

/// A height split into whole feet and whole inches, as imperial heights are read.
struct FeetAndInches: Hashable {
    var feet: Int
    var inches: Int

    init(_ height: Measurement<UnitLength>) {
        let totalInches = Int(height.converted(to: .inches).value.rounded())
        feet = totalInches / 12
        inches = totalInches % 12
    }
}
