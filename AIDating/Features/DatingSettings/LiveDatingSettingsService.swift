/// Real `GET` / `PATCH /me/dating-settings`. Uses the authorized client.
nonisolated struct LiveDatingSettingsService: DatingSettingsService {
    let client: APIClient

    func fetch() async throws -> DatingSettings {
        try await client.get("me/dating-settings")
    }

    /// Sends only the non-nil fields; returns the full settings.
    func update(_ patch: DatingSettingsPatch) async throws -> DatingSettings {
        try await client.patch("me/dating-settings", body: patch)
    }
}
