import Foundation
@testable import AIDating

// MOCK: in-memory (optionally UserDefaults-backed) dating settings.
actor MockDatingSettingsService: DatingSettingsService {
    private static let storageKey = "mock.datingSettings"

    private var settings: DatingSettings
    private let persists: Bool
    private(set) var receivedPatches: [DatingSettingsPatch] = []

    init(settings: DatingSettings = .empty, persists: Bool = false) {
        self.persists = persists
        if persists,
           let data = UserDefaults.standard.data(forKey: Self.storageKey),
           let stored = try? JSONDecoder().decode(DatingSettings.self, from: data) {
            self.settings = stored
        } else {
            self.settings = settings
        }
    }

    static func resetStored() {
        UserDefaults.standard.removeObject(forKey: storageKey)
    }

    func fetch() async throws -> DatingSettings { settings }

    func update(_ patch: DatingSettingsPatch) async throws -> DatingSettings {
        receivedPatches.append(patch)
        // Server rules: agent mode needs opt-in, stored or in the same request,
        // and opt-in can't be turned off while mode is agent.
        let resultingMode = patch.mode ?? settings.mode
        let resultingOptIn = patch.agentOptIn ?? settings.agentOptIn
        if resultingMode == .agent, !resultingOptIn {
            throw APIError(statusCode: 409, code: .agentConsentRequired, message: "Agent mode requires consent")
        }
        if let mode = patch.mode { settings.mode = mode }
        if let optIn = patch.agentOptIn { settings.agentOptIn = optIn }
        if let version = patch.agentConsentVersion { settings.agentConsentVersion = version }
        if let topics = patch.sharedTopics { settings.sharedTopics = topics }
        if persists, let data = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
        return settings
    }
}
