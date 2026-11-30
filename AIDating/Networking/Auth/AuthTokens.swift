import Foundation

/// Bearer access token (JWT, ~15 min) plus a single-use refresh token.
nonisolated struct AuthTokens: Codable, Equatable, Sendable {
    let accessToken: String
    let refreshToken: String
    let expiresAt: Date

    /// True when the access token expires within `margin` seconds.
    func isExpiring(within margin: TimeInterval = 30, now: Date = .now) -> Bool {
        expiresAt.timeIntervalSince(now) < margin
    }
}

/// Wire shape of `session`: `{ accessToken, expiresIn, refreshToken }`.
nonisolated struct SessionPayload: Decodable, Sendable {
    let accessToken: String
    let expiresIn: Int
    let refreshToken: String

    func tokens(now: Date = .now) -> AuthTokens {
        AuthTokens(accessToken: accessToken, refreshToken: refreshToken, expiresAt: now.addingTimeInterval(TimeInterval(expiresIn)))
    }
}
