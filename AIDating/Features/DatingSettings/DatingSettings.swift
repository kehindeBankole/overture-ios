/// 1:1 with the user. `mode` stays nil until the user confirms How You Date.
nonisolated struct DatingSettings: Codable, Equatable, Sendable {
    var mode: DatingMode?
    var agentOptIn: Bool
    /// Consent version from Meet Your Agent (same pattern as rules consent).
    var agentConsentVersion: String?
    var sharedTopics: [AgentTopic]
    // `agentConsentAt` is set by the server and never sent, so it isn't modelled here.

    static let empty = DatingSettings(mode: nil, agentOptIn: false, agentConsentVersion: nil, sharedTopics: [])
}
