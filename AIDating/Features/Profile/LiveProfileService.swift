/// Own profile over the unified users API: `GET /me` → `.profile`, `PATCH /me`.
/// `PATCH /me` returns the full /me response, including the server's `onboardingStep`.
nonisolated struct LiveProfileService: ProfileService {
    let client: APIClient

    func fetchMyProfile() async throws -> Profile {
        let me: MeResponse = try await client.get("me")
        return me.profile
    }

    func updateMyProfile(_ patch: ProfilePatch) async throws -> MeResponse {
        try await client.patch("me", body: patch)
    }

    func updateDetail(_ patch: DetailPatch) async throws -> MeResponse {
        try await client.patch("me", body: patch)
    }
}
