/// Result of any "Continue with …" call. One call covers both log in and sign up.
nonisolated struct AuthResult: Equatable, Sendable {
    let session: AuthSession
    /// True when this call created the account. New users go to Community Rules.
    let isNewUser: Bool
}
