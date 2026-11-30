/// Where a match came from. `agentIntro` shows the sparkles badge.
nonisolated enum MatchSource: String, Decodable, Sendable {
    case discover
    case agentIntro = "agent_intro"
    case unknown

    init(from decoder: any Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = MatchSource(rawValue: raw) ?? .unknown
    }
}
