import Foundation

/// A country the server accepts: a real ISO 3166-1 alpha-2 code with its localized name.
nonisolated struct Country: Identifiable, Hashable, Sendable {
    let code: String
    let name: String
    var id: String { code }
}

nonisolated enum CountryCatalog {
    /// Every real country, sorted by localized name. Excludes the user-assigned and special
    /// codes the server rejects: ZZ, EU, UN, XA–XZ and QM–QZ.
    static func all(locale: Locale = .current) -> [Country] {
        Locale.Region.isoRegions
            .filter { $0.subRegions.isEmpty && isAccepted($0.identifier) }
            .map { Country(code: $0.identifier, name: name(for: $0.identifier, locale: locale)) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    /// The phone's region, if it's a country the server accepts. Otherwise nil (field stays empty).
    static func defaultCode(locale: Locale = .current) -> String? {
        guard let code = locale.region?.identifier, isAccepted(code) else { return nil }
        return code
    }

    static func name(for code: String, locale: Locale = .current) -> String {
        locale.localizedString(forRegionCode: code) ?? code
    }

    static func isAccepted(_ code: String) -> Bool {
        let code = code.uppercased()
        guard code.count == 2, code.allSatisfy({ $0.isASCII && $0.isLetter }) else { return false }
        if ["ZZ", "EU", "UN"].contains(code) { return false }
        let first = code.first!, second = code.last!
        if first == "X" { return false }
        if first == "Q", ("M"..."Z").contains(second) { return false }
        return true
    }
}
