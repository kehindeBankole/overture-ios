import Foundation

/// Real `POST /auth/login`, `/auth/register` and `/auth/refresh`.
/// Password reset: `/auth/password-reset/{request-code, verify-code, set-password}`.
/// Apple and Google aren't on the server yet, so they fail with "not available yet".
nonisolated struct LiveAuthService: AuthService {
    /// Unauthenticated client: auth endpoints don't take a bearer token.
    let client: APIClient
    let sessionManager: SessionManager
    /// Read on each use: `UserDefaults` isn't `Sendable`, so it can't be a stored property here.
    private var defaults: UserDefaults { .standard }

    private static let infoKey = "auth.sessionInfo"

    private struct Credentials: Encodable, Sendable {
        let email: String
        let password: String
    }

    private struct AuthResponse: Decodable, Sendable {
        let session: SessionPayload
        let isNewUser: Bool
    }

    private struct EmailRequest: Encodable, Sendable { let email: String }
    private struct VerifyCodeRequest: Encodable, Sendable { let email: String; let code: String }
    private struct ResetTokenResponse: Decodable, Sendable { let resetToken: String }
    private struct OKResponse: Decodable, Sendable { let ok: Bool? }
    private struct SetPasswordRequest: Encodable, Sendable {
        let resetToken: String
        let password: String
        let confirmPassword: String
    }

    private struct RefreshRequest: Encodable, Sendable {
        let refreshToken: String
    }

    private struct RefreshResponse: Decodable, Sendable {
        let session: SessionPayload
    }

    /// Wires `SessionManager` to `POST /auth/refresh`. Call once at startup.
    func installRefresher() async {
        let client = client
        await sessionManager.setRefresher { refreshToken in
            let response: RefreshResponse = try await client.post("auth/refresh", body: RefreshRequest(refreshToken: refreshToken))
            return response.session.tokens()
        }
    }

    func currentSession() async -> AuthSession? {
        guard await sessionManager.hasSession else { return nil }
        return storedInfo() ?? AuthSession(email: "")
    }

    func logIn(email: String, password: String) async throws -> AuthResult {
        let response: AuthResponse = try await client.post("auth/login", body: Credentials(email: email, password: password))
        return await start(response, email: email)
    }

    func signUp(_ request: SignUpRequest) async throws -> AuthResult {
        let response: AuthResponse = try await client.post("auth/register", body: request)
        return await start(response, email: request.email)
    }

    func continueWithApple(identityToken: String) async throws -> AuthResult {
        throw APIError.featureUnavailable // not on the server yet
    }

    func continueWithGoogle(idToken: String) async throws -> AuthResult {
        throw APIError.featureUnavailable // not on the server yet
    }

    func requestPasswordReset(email: String) async throws {
        let _: OKResponse = try await client.post("auth/password-reset/request-code", body: EmailRequest(email: email))
    }

    func verifyResetCode(email: String, code: String) async throws -> String {
        let response: ResetTokenResponse = try await client.post(
            "auth/password-reset/verify-code", body: VerifyCodeRequest(email: email, code: code)
        )
        return response.resetToken
    }

    func resetPassword(email: String, token: String, newPassword: String, confirmPassword: String) async throws -> AuthResult {
        let response: AuthResponse = try await client.post(
            "auth/password-reset/set-password",
            body: SetPasswordRequest(resetToken: token, password: newPassword, confirmPassword: confirmPassword)
        )
        return await start(response, email: email)
    }

    func signOut() async {
        await sessionManager.signOut()
        defaults.removeObject(forKey: Self.infoKey)
    }

    // MARK: Private

    private func start(_ response: AuthResponse, email: String) async -> AuthResult {
        await sessionManager.signIn(with: response.session.tokens())
        let info = AuthSession(email: email)
        store(info)
        return AuthResult(session: info, isNewUser: response.isNewUser)
    }

    private func storedInfo() -> AuthSession? {
        defaults.data(forKey: Self.infoKey).flatMap { try? JSONDecoder().decode(AuthSession.self, from: $0) }
    }

    private func store(_ info: AuthSession) {
        if let data = try? JSONEncoder().encode(info) { defaults.set(data, forKey: Self.infoKey) }
    }

    /// Clears everything stored for the session (launch argument `-resetSession`).
    static func resetStored(defaults: UserDefaults = .standard, tokens: any TokenStore = KeychainTokenStore()) {
        defaults.removeObject(forKey: infoKey)
        tokens.clear()
    }
}

nonisolated extension APIError {
    /// The backend doesn't offer this yet. Shown as "This isn't available yet."
    static let featureUnavailable = APIError(statusCode: 501, code: .unknown, message: "Not available yet")
}
