import Foundation

/// One match from `GET /matches`. Both people see it, newest first.
nonisolated struct Match: Decodable, Identifiable, Hashable, Sendable {
    let matchId: String
    let source: MatchSource
    let matchedAt: Date
    let person: PersonCard

    var id: String { matchId }

    init(matchId: String, source: MatchSource, matchedAt: Date, person: PersonCard) {
        self.matchId = matchId
        self.source = source
        self.matchedAt = matchedAt
        self.person = person
    }

    private enum CodingKeys: String, CodingKey {
        case matchId, source, matchedAt, person
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        matchId = try container.decode(String.self, forKey: .matchId)
        source = try container.decode(MatchSource.self, forKey: .source)
        person = try container.decode(PersonCard.self, forKey: .person)
        // ISO 8601 with milliseconds, e.g. "2026-11-28T21:53:56.153Z".
        let raw = try container.decode(String.self, forKey: .matchedAt)
        guard let date = (try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(raw))
            ?? (try? Date.ISO8601FormatStyle().parse(raw)) else {
            throw DecodingError.dataCorruptedError(forKey: .matchedAt, in: container, debugDescription: "Not ISO 8601: \(raw)")
        }
        matchedAt = date
    }

    // Hashable/Equatable on the id, so a Match can be a navigation value.
    static func == (lhs: Match, rhs: Match) -> Bool { lhs.matchId == rhs.matchId }
    func hash(into hasher: inout Hasher) { hasher.combine(matchId) }
}
