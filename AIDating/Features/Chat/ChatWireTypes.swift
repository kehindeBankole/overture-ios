import Foundation

/// A message as the server sends it. `clientMessageId` is set only on your own.
nonisolated struct ServerMessage: Decodable, Hashable, Sendable {
    let id: String
    let text: String
    let fromMe: Bool
    let sentAt: Date
    let clientMessageId: UUID?
    /// Absent on the conversation list's light preview.
    let replyTo: ReplyPreview?
    let reactions: [MessageReaction]

    private enum CodingKeys: String, CodingKey { case id, text, fromMe, sentAt, clientMessageId, replyTo, reactions }

    init(id: String, text: String, fromMe: Bool, sentAt: Date, clientMessageId: UUID?, replyTo: ReplyPreview? = nil, reactions: [MessageReaction] = []) {
        self.id = id
        self.text = text
        self.fromMe = fromMe
        self.sentAt = sentAt
        self.clientMessageId = clientMessageId
        self.replyTo = replyTo
        self.reactions = reactions
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        text = try c.decode(String.self, forKey: .text)
        fromMe = try c.decode(Bool.self, forKey: .fromMe)
        sentAt = try ISODate.decode(c.decode(String.self, forKey: .sentAt))
        clientMessageId = try c.decodeIfPresent(String.self, forKey: .clientMessageId).flatMap(UUID.init(uuidString:))
        replyTo = try? c.decodeIfPresent(ReplyPreview.self, forKey: .replyTo)
        reactions = MessageReaction.decodeList(try? c.decodeIfPresent([MessageReaction.LossyReaction].self, forKey: .reactions))
    }
}

/// `GET /conversations`: matches with no messages yet, chats newest activity first, and the
/// total unread for the tab badge.
nonisolated struct ConversationsResponse: Decodable, Sendable {
    nonisolated struct NewMatch: Decodable, Sendable {
        let matchId: String
        let matchedAt: Date
        let person: PersonCard

        private enum CodingKeys: String, CodingKey { case matchId, matchedAt, person }

        init(from decoder: any Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            matchId = try c.decode(String.self, forKey: .matchId)
            matchedAt = try ISODate.decode(c.decode(String.self, forKey: .matchedAt))
            person = try c.decode(PersonCard.self, forKey: .person)
        }
    }

    nonisolated struct Conversation: Decodable, Sendable {
        let matchId: String
        let person: PersonCard
        let lastMessage: ServerMessage
        let unreadCount: Int
    }

    let newMatches: [NewMatch]
    let conversations: [Conversation]
    let totalUnread: Int
}

/// `GET /conversations/{matchId}/messages`: newest first; `nextCursor` → `before` for older.
nonisolated struct MessagesPage: Decodable, Sendable {
    let messages: [ServerMessage]
    let nextCursor: String?
}

/// ISO 8601 with or without fractional seconds.
nonisolated enum ISODate {
    struct Invalid: Error {}

    static func decode(_ raw: String) throws -> Date {
        if let date = try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(raw) { return date }
        if let date = try? Date.ISO8601FormatStyle().parse(raw) { return date }
        throw Invalid()
    }
}
