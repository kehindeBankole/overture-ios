import Foundation
@testable import AIDating

// MOCK: stands in for the auth endpoints when running with `-useMockServices`. Test accounts:
// - Log in with `existing@example.com` / `password123`.
// - Any other email or password on Log in: 401 UNAUTHORIZED.
// - Sign up with `existing@example.com` (or an email created this run): EMAIL_TAKEN.
// - Forgot password: any email "gets" a code; the code is always `123456`.
// The session is kept in UserDefaults when `persists` is true, so relaunching resumes onboarding.
actor MockAuthService: AuthService {
    static let existingEmail = "existing@example.com"
    static let existingPassword = "password123"
    static let resetCode = "123456"
    private static let storageKey = "mock.authSession"

    private var session: AuthSession?
    /// Accounts created during this run (email → password).
    private var createdAccounts: [String: String] = [:]
    private(set) var receivedSignUps: [SignUpRequest] = []
    private var wrongCodeAttempts = 0
    private let persists: Bool
    private let latency: Duration
    private let now: @Sendable () -> Date

    init(session: AuthSession? = nil, persists: Bool = false, latency: Duration = .zero, now: @escaping @Sendable () -> Date = { .now }) {
        self.persists = persists
        self.latency = latency
        self.now = now
        if persists,
           let data = UserDefaults.standard.data(forKey: Self.storageKey),
           let stored = try? JSONDecoder().decode(AuthSession.self, from: data) {
            self.session = stored
        } else {
            self.session = session
        }
    }

    /// Clears the stored mock session (launch argument `-resetSession`).
    static func resetStoredSession() {
        UserDefaults.standard.removeObject(forKey: storageKey)
    }

    func currentSession() async -> AuthSession? { session }

    func logIn(email: String, password: String) async throws -> AuthResult {
        try await Task.sleep(for: latency)
        let key = email.lowercased()
        guard (key == Self.existingEmail && password == Self.existingPassword) || createdAccounts[key] == password else {
            throw APIError(statusCode: 401, code: .unauthorized, message: "Email or password is incorrect.")
        }
        return store(AuthSession(email: email), isNew: false)
    }

    func signUp(_ request: SignUpRequest) async throws -> AuthResult {
        try await Task.sleep(for: latency)
        receivedSignUps.append(request)
        let key = request.email.lowercased()
        if let birth = BirthDate.date(from: request.dateOfBirth), BirthDate.age(of: birth, on: now()) < BirthDate.minimumAge {
            throw APIError(statusCode: 403, code: .underAge, message: "You must be at least 18")
        }
        if key == Self.existingEmail || createdAccounts[key] != nil {
            throw APIError(statusCode: 409, code: .emailTaken, message: "Email already registered")
        }
        guard request.password.count >= 8 else {
            throw APIError(statusCode: 400, code: .weakPassword, message: "Password too weak")
        }
        guard request.rulesVersion == CommunityRules.version else {
            throw APIError(statusCode: 400, code: .validationFailed, message: "Validation failed",
                           fields: [APIFieldError(path: "rulesVersion", message: "Agree to the current Community Rules.")])
        }
        createdAccounts[key] = request.password
        return store(AuthSession(email: request.email), isNew: true)
    }

    func continueWithApple(identityToken: String) async throws -> AuthResult {
        try await Task.sleep(for: latency)
        return store(AuthSession(email: "apple-user@privaterelay.appleid.com"), isNew: false)
    }

    func continueWithGoogle(idToken: String) async throws -> AuthResult {
        try await Task.sleep(for: latency)
        return store(AuthSession(email: "google-user@gmail.com"), isNew: false)
    }

    func signOut() async {
        session = nil
        if persists { Self.resetStoredSession() }
    }

    func requestPasswordReset(email: String) async throws {
        try await Task.sleep(for: latency)
        wrongCodeAttempts = 0
    }

    func verifyResetCode(email: String, code: String) async throws -> String {
        try await Task.sleep(for: latency)
        guard code == Self.resetCode, wrongCodeAttempts < 5 else {
            wrongCodeAttempts += 1
            throw APIError(statusCode: 400, code: .invalidResetCode, message: "That code is incorrect or has expired.")
        }
        return "mock-reset-token:\(email.lowercased())"
    }

    func resetPassword(email: String, token: String, newPassword: String, confirmPassword: String) async throws -> AuthResult {
        try await Task.sleep(for: latency)
        guard newPassword == confirmPassword else {
            throw APIError(statusCode: 400, code: .validationFailed, message: "Validation failed",
                           fields: [APIFieldError(path: "confirmPassword", message: "Passwords don't match.")])
        }
        guard newPassword.count >= 8 else {
            throw APIError(statusCode: 400, code: .weakPassword, message: "Password too weak")
        }
        guard token.hasPrefix("mock-reset-token:") else {
            throw APIError(statusCode: 400, code: .invalidResetToken, message: "This reset has expired. Request a new code.")
        }
        createdAccounts[email.lowercased()] = newPassword
        return store(AuthSession(email: email), isNew: false)
    }

    @discardableResult
    private func store(_ new: AuthSession, isNew: Bool) -> AuthResult {
        session = new
        if persists, let data = try? JSONEncoder().encode(new) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
        return AuthResult(session: new, isNewUser: isNew)
    }
}
