/// Profile options and other people's full profiles.
nonisolated protocol ProfileOptionsService: Sendable {
    /// `GET /profile-options`.
    func fetchOptions() async throws -> ProfileOptions
    /// `GET /people/{userId}`: the full profile, for opening someone from Matches or Saved.
    /// 404 if they're no longer visible to you.
    func fetchPerson(_ userId: String) async throws -> PersonCard
}

nonisolated struct LiveProfileOptionsService: ProfileOptionsService {
    let client: APIClient

    func fetchOptions() async throws -> ProfileOptions {
        try await client.get("profile-options")
    }

    func fetchPerson(_ userId: String) async throws -> PersonCard {
        try await client.get("people/\(userId)")
    }
}
