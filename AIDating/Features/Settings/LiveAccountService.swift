/// `DELETE /me` and `POST /me/password`. Uses the authorized client.
nonisolated struct LiveAccountService: AccountService {
    let client: APIClient
    let sessionManager: SessionManager

    /// 204. The access token stops working at once; the caller clears the session.
    func deleteAccount() async throws {
        let _: EmptyResponse = try await client.delete("me")
    }

    func changePassword(current: String, new: String) async throws {
        let response: SessionResponse = try await client.post(
            "me/password",
            body: PasswordChange(currentPassword: current, newPassword: new)
        )
        // The old refresh token is dead now: keep the new session or the next refresh fails.
        await sessionManager.signIn(with: response.session.tokens())
    }
}

private nonisolated struct PasswordChange: Encodable {
    let currentPassword: String
    let newPassword: String
}

private nonisolated struct SessionResponse: Decodable {
    let session: SessionPayload
}
