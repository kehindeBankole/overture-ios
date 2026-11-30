/// The signed-in account. Tokens live in `SessionManager`; this is only what the UI needs.
/// Rules consent is recorded at sign-up, so it isn't tracked here.
nonisolated struct AuthSession: Codable, Equatable, Sendable {
    var email: String
}
