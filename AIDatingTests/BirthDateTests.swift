import Foundation
import Testing
@testable import AIDating

struct BirthDateTests {
    private let calendar = Calendar(identifier: .gregorian)

    private func date(_ string: String) -> Date {
        BirthDate.date(from: string)!
    }

    @Test func roundTripsAPIString() {
        #expect(BirthDate.string(from: date("1998-03-12")) == "1998-03-12")
    }

    @Test func ageTurnsOnBirthday() {
        let birth = date("2008-06-15")
        #expect(BirthDate.age(of: birth, on: date("2026-06-14"), calendar: calendar) == 17)
        #expect(BirthDate.age(of: birth, on: date("2026-06-15"), calendar: calendar) == 18)
    }

    @Test func rejectsMalformedString() {
        #expect(BirthDate.date(from: "12/03/1998") == nil)
    }
}
