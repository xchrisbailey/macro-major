/// The sex the Mifflin-St Jeor formula asks for. It only picks the formula's constant;
/// Check-ins correct the estimate from the user's own intake and weight.
public enum Sex: String, CaseIterable, Identifiable, Codable, Hashable, Sendable {
    // Raw values are stored in the user database; never rename them.
    case female
    case male

    public var id: Self { self }
}
