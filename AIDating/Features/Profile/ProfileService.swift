/// Own-profile API. Live: `LiveProfileService`. Test double: `MockProfileService` (test target).
nonisolated protocol ProfileService: Sendable {
    func fetchMyProfile() async throws -> Profile
    /// `PATCH /me`: returns the full /me response, so callers route from `onboardingStep`.
    func updateMyProfile(_ patch: ProfilePatch) async throws -> MeResponse
    /// One profile detail. A nil value clears it.
    func updateDetail(_ patch: DetailPatch) async throws -> MeResponse
}
