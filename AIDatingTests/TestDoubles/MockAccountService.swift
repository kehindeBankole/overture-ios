import Foundation
@testable import AIDating

actor MockAccountService: AccountService {
    private var error: (any Error)?
    private(set) var deleteCount = 0

    init(failingWith error: (any Error)? = nil) {
        self.error = error
    }

    func deleteAccount() async throws {
        if let error { throw error }
        deleteCount += 1
    }

    private(set) var passwordChanges: [(current: String, new: String)] = []
    var passwordError: (any Error)?

    func failPasswordChange(with error: any Error) {
        passwordError = error
    }

    func changePassword(current: String, new: String) async throws {
        if let passwordError { throw passwordError }
        passwordChanges.append((current, new))
    }
}
