/// `GET /home`. Live: `LiveHomeService`. 403 ONBOARDING_INCOMPLETE before setup is done.
nonisolated protocol HomeService: Sendable {
    func fetchHome() async throws -> HomeData
}

nonisolated struct LiveHomeService: HomeService {
    let client: APIClient

    func fetchHome() async throws -> HomeData {
        try await client.get("home")
    }
}
