/// Account API. Live: `LiveAuthService`. Test double: `MockAuthService` (test target).
nonisolated protocol AuthService: Sendable {
    func currentSession() async -> AuthSession?
    /// Wrong email or password is 401 UNAUTHORIZED.
    func logIn(email: String, password: String) async throws -> AuthResult
    /// UNDER_18 (403), EMAIL_TAKEN (409), WEAK_PASSWORD or VALIDATION_FAILED (400).
    func signUp(_ request: SignUpRequest) async throws -> AuthResult
    /// Exchanges a Sign in with Apple identity token for a session.
    func continueWithApple(identityToken: String) async throws -> AuthResult
    /// Exchanges a Google ID token for a session.
    func continueWithGoogle(idToken: String) async throws -> AuthResult

    // Forgot password
    /// Always succeeds for a valid email, whether or not an account exists.
    func requestPasswordReset(email: String) async throws
    /// Returns a reset token (valid 10 min). INVALID_RESET_CODE for a wrong, expired or used
    /// code; after 5 wrong tries the code is dead even if the right one follows.
    func verifyResetCode(email: String, code: String) async throws -> String
    /// Sets the new password, revokes every other device's session, and logs this device in.
    /// VALIDATION_FAILED (confirmPassword), WEAK_PASSWORD or INVALID_RESET_TOKEN.
    func resetPassword(email: String, token: String, newPassword: String, confirmPassword: String) async throws -> AuthResult
    /// Forgets the session (tokens included).
    func signOut() async
}
