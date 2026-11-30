import Foundation

/// Chat API. Live: `LiveChatService`. Test double: `MockChatService` (test target).
/// 404 on any of these: not your match any more (unmatched) → remove the chat locally.
nonisolated protocol ChatService: Sendable {
    func fetchConversations() async throws -> ConversationsResponse
    func fetchMessages(_ matchId: String, before cursor: String?) async throws -> MessagesPage
    /// Same `clientMessageId` on every retry: the server stores the message once.
    func send(_ matchId: String, clientMessageId: UUID, text: String, replyToMessageId: String?) async throws -> ServerMessage
    /// Tapback: the same one as mine removes it, another replaces it. Returns all reactions.
    func react(_ matchId: String, messageId: String, reaction: Tapback) async throws -> [MessageReaction]
    func markRead(_ matchId: String) async throws
    /// Hides the chat for both people; they can never match again.
    func unmatch(_ matchId: String) async throws
}

nonisolated struct LiveChatService: ChatService {
    let client: APIClient

    func fetchConversations() async throws -> ConversationsResponse {
        try await client.get("conversations")
    }

    func fetchMessages(_ matchId: String, before cursor: String?) async throws -> MessagesPage {
        var path = "conversations/\(matchId)/messages?limit=30"
        if let cursor, let encoded = cursor.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
            path += "&before=\(encoded)"
        }
        return try await client.get(path)
    }

    func send(_ matchId: String, clientMessageId: UUID, text: String, replyToMessageId: String?) async throws -> ServerMessage {
        let response: SentMessage = try await client.post(
            "conversations/\(matchId)/messages",
            body: OutgoingMessage(clientMessageId: clientMessageId.uuidString.lowercased(), text: text, replyToMessageId: replyToMessageId)
        )
        return response.message
    }

    func react(_ matchId: String, messageId: String, reaction: Tapback) async throws -> [MessageReaction] {
        let response: ReactionResponse = try await client.post(
            "conversations/\(matchId)/messages/\(messageId)/reaction",
            body: ReactionBody(reaction: reaction.rawValue)
        )
        return MessageReaction.decodeList(response.reactions)
    }

    func markRead(_ matchId: String) async throws {
        let _: EmptyResponse = try await client.post("conversations/\(matchId)/read")
    }

    func unmatch(_ matchId: String) async throws {
        let _: EmptyResponse = try await client.delete("matches/\(matchId)")
    }
}

private nonisolated struct OutgoingMessage: Encodable {
    let clientMessageId: String
    let text: String
    let replyToMessageId: String?
}

private nonisolated struct ReactionBody: Encodable {
    let reaction: String
}

private nonisolated struct ReactionResponse: Decodable {
    let reactions: [MessageReaction.LossyReaction]
}

private nonisolated struct SentMessage: Decodable {
    let message: ServerMessage
}
