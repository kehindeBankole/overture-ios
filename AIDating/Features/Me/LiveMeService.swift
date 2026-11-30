/// Real `GET /me`. Uses the authorized client.
nonisolated struct LiveMeService: MeService {
    let client: APIClient

    func fetchMe() async throws -> MeResponse {
        try await client.get("me")
    }
}
