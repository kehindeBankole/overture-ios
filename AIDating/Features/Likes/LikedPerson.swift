import Foundation

/// Someone I liked who hasn't liked me back yet (`GET /discover/likes`).
nonisolated struct LikedPerson: Decodable, Identifiable, Hashable, Sendable {
    let likedAt: Date
    let person: PersonCard

    var id: String { person.userId }

    init(likedAt: Date, person: PersonCard) {
        self.likedAt = likedAt
        self.person = person
    }

    private enum CodingKeys: String, CodingKey { case likedAt, person }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        person = try container.decode(PersonCard.self, forKey: .person)
        let raw = try container.decode(String.self, forKey: .likedAt)
        guard let date = (try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(raw))
            ?? (try? Date.ISO8601FormatStyle().parse(raw)) else {
            throw DecodingError.dataCorruptedError(forKey: .likedAt, in: container, debugDescription: "Not ISO 8601: \(raw)")
        }
        likedAt = date
    }
}

/// `GET /discover/likes?limit=30&before=` page, newest first. `total` is the full count (the
/// Matches row and the subtitle); `nextCursor` is passed as `before` for the next page.
nonisolated struct LikesPage: Decodable, Sendable {
    let total: Int
    let likes: [LikedPerson]
    let nextCursor: String?

    init(total: Int, likes: [LikedPerson], nextCursor: String? = nil) {
        self.total = total
        self.likes = likes
        self.nextCursor = nextCursor
    }
}
