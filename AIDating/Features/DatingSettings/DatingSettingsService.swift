/// Dating mode, agent consent and boundaries. Live: `LiveDatingSettingsService`.
/// Test double: `MockDatingSettingsService` (test target).
nonisolated protocol DatingSettingsService: Sendable {
    func fetch() async throws -> DatingSettings
    func update(_ patch: DatingSettingsPatch) async throws -> DatingSettings
}
