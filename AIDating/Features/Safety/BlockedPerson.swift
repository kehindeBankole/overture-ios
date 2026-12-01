import Foundation

/// One person in Blocked: who, and when you blocked them.
nonisolated struct BlockedPerson: Decodable, Identifiable, Hashable, Sendable {
    let blockedAt: Date
    let person: PersonCard

    var id: String { person.userId }

    init(blockedAt: Date, person: PersonCard) {
        self.blockedAt = blockedAt
        self.person = person
    }

    private enum CodingKeys: String, CodingKey { case blockedAt, person }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        person = try container.decode(PersonCard.self, forKey: .person)
        let raw = try container.decode(String.self, forKey: .blockedAt)
        guard let date = (try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(raw))
            ?? (try? Date.ISO8601FormatStyle().parse(raw)) else {
            throw DecodingError.dataCorruptedError(forKey: .blockedAt, in: container, debugDescription: "Not ISO 8601: \(raw)")
        }
        blockedAt = date
    }
}

/// `GET /me/blocked`.
nonisolated struct BlockedList: Decodable, Sendable {
    let blocked: [BlockedPerson]
}
