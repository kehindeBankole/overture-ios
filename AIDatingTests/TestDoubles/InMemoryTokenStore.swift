import Synchronization
@testable import AIDating

/// Token store for tests and previews.
nonisolated final class InMemoryTokenStore: TokenStore {
    private let tokens: Mutex<AuthTokens?>

    init(_ tokens: AuthTokens? = nil) {
        self.tokens = Mutex(tokens)
    }

    func load() -> AuthTokens? { tokens.withLock { $0 } }
    func save(_ new: AuthTokens) { tokens.withLock { $0 = new } }
    func clear() { tokens.withLock { $0 = nil } }
}
