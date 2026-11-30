/// Which agent topics are allowed. A `Bool` subscript lets each Toggle bind with
/// `$model.sharedTopics[topic]` (a dictionary `default:` subscript can't form a key path).
nonisolated struct AgentTopicSelection: Equatable, Sendable {
    private(set) var enabled: Set<AgentTopic> = []

    init(_ topics: some Sequence<AgentTopic> = []) {
        enabled = Set(topics)
    }

    subscript(topic: AgentTopic) -> Bool {
        get { enabled.contains(topic) }
        set {
            if newValue { enabled.insert(topic) } else { enabled.remove(topic) }
        }
    }

    /// Enabled topics in a stable order, for sending to the API.
    var ordered: [AgentTopic] { AgentTopic.allCases.filter(enabled.contains) }
}
