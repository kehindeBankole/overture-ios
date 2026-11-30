/// `POST /auth/register`: the account is created once, at Sign Up, with everything collected
/// before it. Send only after the client-side age check passes (the server re-checks: UNDER_18).
nonisolated struct SignUpRequest: Encodable, Equatable, Sendable {
    let email: String
    let password: String
    /// 1–50 characters, trimmed.
    let displayName: String
    /// "YYYY-MM-DD"
    let dateOfBirth: String
    /// ISO 3166-1 alpha-2.
    let country: String
    /// Community Rules version the user agreed to at sign-up.
    let rulesVersion: String
}
