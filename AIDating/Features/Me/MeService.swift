/// `GET /me`. Called on cold start and after log in, register and password reset.
nonisolated protocol MeService: Sendable {
    func fetchMe() async throws -> MeResponse
}
