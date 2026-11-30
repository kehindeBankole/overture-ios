/// Account actions from Settings. Live: `LiveAccountService`. Test double: `MockAccountService` (test target).
nonisolated protocol AccountService: Sendable {
    /// Deletes the account and everything in it. Can't be undone.
    func deleteAccount() async throws
    /// Changes the password and replaces the stored session (every other device is signed out,
    /// and so is this device's old refresh token). INVALID_CURRENT_PASSWORD, WEAK_PASSWORD or
    /// VALIDATION_FAILED (new = current), all 400.
    func changePassword(current: String, new: String) async throws
}
