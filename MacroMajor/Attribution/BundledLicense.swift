import Foundation

/// Open-source work shipped inside the app whose licence asks for its text to come along.
enum BundledLicense: CaseIterable, Hashable, Identifiable {
    case katagami
    case grdb

    var id: Self { self }

    var name: String {
        switch self {
        case .katagami: "Katagami"
        case .grdb: "GRDB"
        }
    }

    var licenseName: String {
        switch self {
        case .katagami: "SIL Open Font License 1.1"
        case .grdb: "MIT License"
        }
    }

    var homepage: URL {
        switch self {
        case .katagami: URL.validated("https://github.com/Kevin-Liu-01/Katagami")
        case .grdb: URL.validated("https://github.com/groue/GRDB.swift")
        }
    }

    /// The licence text as shipped in the bundle, or `nil` if the file is missing.
    func text(in bundle: Bundle = .main) -> String? {
        let resource = switch self {
        case .katagami: "Katagami-OFL"
        case .grdb: "GRDB-LICENSE"
        }
        guard let url = bundle.url(forResource: resource, withExtension: "txt") else { return nil }
        return try? String(contentsOf: url, encoding: .utf8)
    }
}
