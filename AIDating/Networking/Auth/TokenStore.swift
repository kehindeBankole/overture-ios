/// Where tokens live between launches. Production: `KeychainTokenStore`.
nonisolated protocol TokenStore: Sendable {
    func load() -> AuthTokens?
    func save(_ tokens: AuthTokens)
    func clear()
}
