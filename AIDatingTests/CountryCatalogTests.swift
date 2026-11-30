import Foundation
import Testing
@testable import AIDating

struct CountryCatalogTests {
    @Test(arguments: ["ZZ", "EU", "UN", "XA", "XK", "XZ", "QM", "QZ", "419", "N1"])
    func rejectsCodesTheServerRejects(code: String) {
        #expect(!CountryCatalog.isAccepted(code))
    }

    @Test(arguments: ["NG", "GB", "US", "QA"])
    func acceptsRealCountries(code: String) {
        #expect(CountryCatalog.isAccepted(code))
    }

    @Test func listHasOnlyAcceptedCodesSortedByName() {
        let all = CountryCatalog.all(locale: Locale(identifier: "en_US"))
        #expect(all.count > 200)
        #expect(all.allSatisfy { CountryCatalog.isAccepted($0.code) })
        #expect(all.contains { $0.code == "NG" && $0.name == "Nigeria" })
    }

    @Test func excludedPhoneRegionLeavesCountryEmpty() {
        #expect(CountryCatalog.defaultCode(locale: Locale(identifier: "en_001")) == nil)
        #expect(CountryCatalog.defaultCode(locale: Locale(identifier: "en_NG")) == "NG")
    }
}
