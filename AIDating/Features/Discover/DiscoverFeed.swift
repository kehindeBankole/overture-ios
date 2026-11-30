/// `GET /discover` and `POST /discover/passes/reset`: up to 10 cards, best first, and how many
/// passed people could come back. Empty `cards` shows the empty state; `passedCount > 0` adds
/// "See people you passed".
nonisolated struct DiscoverFeed: Decodable, Sendable {
    let cards: [PersonCard]
    let passedCount: Int

    init(cards: [PersonCard], passedCount: Int = 0) {
        self.cards = cards
        self.passedCount = passedCount
    }

    private enum CodingKeys: String, CodingKey { case cards, passedCount }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        cards = try container.decode([PersonCard].self, forKey: .cards)
        passedCount = try container.decodeIfPresent(Int.self, forKey: .passedCount) ?? 0
    }
}
