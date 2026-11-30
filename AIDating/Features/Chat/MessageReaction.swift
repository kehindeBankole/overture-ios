/// A tapback on a message: at most one per person.
nonisolated struct MessageReaction: Hashable, Sendable, Decodable {
    let reaction: Tapback
    let fromMe: Bool

    init(reaction: Tapback, fromMe: Bool) {
        self.reaction = reaction
        self.fromMe = fromMe
    }

    /// Mine after tapping `tapback`: the same one removes it, another replaces it.
    static func toggling(_ tapback: Tapback, in reactions: [MessageReaction]) -> [MessageReaction] {
        let mine = reactions.first(where: \.fromMe)
        var result = reactions.filter { !$0.fromMe }
        if mine?.reaction != tapback { result.append(MessageReaction(reaction: tapback, fromMe: true)) }
        return result
    }

    /// Drops reactions this version doesn't know.
    static func decodeList(_ raw: [LossyReaction]?) -> [MessageReaction] {
        (raw ?? []).compactMap { item in item.reaction.map { MessageReaction(reaction: $0, fromMe: item.fromMe) } }
    }

    nonisolated struct LossyReaction: Decodable, Sendable {
        let reaction: Tapback?
        let fromMe: Bool

        private enum CodingKeys: String, CodingKey { case reaction, fromMe }

        init(from decoder: any Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            reaction = (try? c.decode(String.self, forKey: .reaction)).flatMap(Tapback.init(rawValue:))
            fromMe = try c.decode(Bool.self, forKey: .fromMe)
        }
    }
}
