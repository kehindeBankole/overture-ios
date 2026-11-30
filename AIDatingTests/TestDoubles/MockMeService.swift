@testable import AIDating
// MOCK: builds `GET /me` from the offline profile and settings services, deriving
// `onboardingStep` with the server's rule.
nonisolated struct MockMeService: MeService {
    let profile: any ProfileService
    let settings: any DatingSettingsService

    func fetchMe() async throws -> MeResponse {
        let profile = try await profile.fetchMyProfile()
        let settings = try await settings.fetch()
        return MeResponse(
            user: .init(id: "mock-user", email: "mock@example.com"),
            profile: profile,
            datingSettings: settings,
            onboardingStep: .derive(profile: profile, settings: settings)
        )
    }
}
