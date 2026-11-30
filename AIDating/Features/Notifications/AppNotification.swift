import Foundation

/// One in-app notification (`GET /notifications`). Switch on the kind; unknown types are
/// kept as `.unknown` and not shown (more will come).
nonisolated struct AppNotification: Decodable, Identifiable, Hashable, Sendable {
    enum Kind: Hashable, Sendable {
        /// "Someone likes you": never who, by design. Tap → Discover.
        case like
        /// "You matched with {name}". Tap → the chat.
        case match(matchId: String, person: PersonCard)
        case unknown
    }

    let id: String
    let createdAt: Date
    let read: Bool
    let kind: Kind

    init(id: String, createdAt: Date, read: Bool, kind: Kind) {
        self.id = id
        self.createdAt = createdAt
        self.read = read
        self.kind = kind
    }

    private enum CodingKeys: String, CodingKey { case id, type, createdAt, read, matchId, person }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        read = try c.decodeIfPresent(Bool.self, forKey: .read) ?? true
        let raw = try c.decode(String.self, forKey: .createdAt)
        createdAt = (try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(raw))
            ?? (try? Date.ISO8601FormatStyle().parse(raw)) ?? .now
        switch try c.decode(String.self, forKey: .type) {
        case "like_received":
            kind = .like
        case "new_match":
            if let matchId = try? c.decode(String.self, forKey: .matchId),
               let person = try? c.decode(PersonCard.self, forKey: .person) {
                kind = .match(matchId: matchId, person: person)
            } else {
                kind = .unknown
            }
        default:
            kind = .unknown
        }
    }
}

/// `GET /notifications?limit=30&before=` page, newest first.
nonisolated struct NotificationsPage: Decodable, Sendable {
    let notifications: [AppNotification]
    let unreadCount: Int
    let nextCursor: String?

    init(notifications: [AppNotification], unreadCount: Int, nextCursor: String? = nil) {
        self.notifications = notifications
        self.unreadCount = unreadCount
        self.nextCursor = nextCursor
    }
}
