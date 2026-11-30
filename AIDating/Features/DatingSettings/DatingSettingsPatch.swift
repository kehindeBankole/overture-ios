/// Partial update for dating settings. Only non-nil fields are sent.
nonisolated struct DatingSettingsPatch: Encodable, Equatable, Sendable {
    var mode: DatingMode?
    var agentOptIn: Bool?
    var agentConsentVersion: String?
    var sharedTopics: [AgentTopic]?
}
