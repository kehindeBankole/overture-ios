import Foundation

/// Owns the tokens and guarantees refreshes never overlap: refresh tokens are single use, and
/// reusing one makes the server sign out every device from that sign-in. Concurrent callers
/// that hit a 401 all await the same in-flight refresh.
actor SessionManager {
    typealias Refresher = @Sendable (_ refreshToken: String) async throws -> AuthTokens

    private var tokens: AuthTokens?
    private var refreshTask: Task<AuthTokens, any Error>?
    private let store: any TokenStore
    private var refresher: Refresher?

    init(store: any TokenStore) {
        self.store = store
        self.tokens = store.load()
    }

    /// Set once at startup; it calls `POST /auth/refresh` with an unauthenticated client.
    func setRefresher(_ refresher: @escaping Refresher) {
        self.refresher = refresher
    }

    var hasSession: Bool { tokens != nil }

    func signIn(with new: AuthTokens) {
        tokens = new
        store.save(new)
    }

    func signOut() {
        refreshTask?.cancel()
        refreshTask = nil
        tokens = nil
        store.clear()
    }

    /// A usable access token, refreshing first if it's about to expire.
    func validAccessToken() async throws -> String? {
        guard let current = tokens else { return nil }
        guard current.isExpiring() else { return current.accessToken }
        return try await refresh(rejecting: current.accessToken).accessToken
    }

    /// Refreshes after `rejected` got a 401. If another caller already refreshed (or is
    /// refreshing), returns that result instead of spending the refresh token twice.
    func refresh(rejecting rejected: String) async throws -> AuthTokens {
        if let refreshTask { return try await refreshTask.value }
        guard let current = tokens else { throw APIError.sessionExpired }
        if current.accessToken != rejected { return current }
        guard let refresher else { throw APIError.sessionExpired }

        let task = Task { try await refresher(current.refreshToken) }
        refreshTask = task
        defer { refreshTask = nil }
        do {
            let new = try await task.value
            signIn(with: new)
            return new
        } catch let error as APIError where (400...403).contains(error.statusCode) {
            // The server rejected the refresh token: the session is over.
            signOut()
            throw APIError.sessionExpired
        } catch {
            // Rate limited (429), server down or offline: keep the session and let the
            // caller show its error. The next request tries the refresh again.
            throw error
        }
    }
}

nonisolated extension APIError {
    /// Refresh failed: the user has to log in again.
    static let sessionExpired = APIError(statusCode: 401, code: .unauthorized, message: "Session expired")
}
