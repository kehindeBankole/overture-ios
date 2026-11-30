import Foundation
@testable import AIDating

/// In-memory chat API. Queue send failures with `failNextSend`.
actor MockChatService: ChatService {
    var conversations: ConversationsResponse
    var pages: [String: MessagesPage] = [:]
    private var sendErrors: [any Error] = []
    private(set) var sentIds: [UUID] = []
    private(set) var readMatchIds: [String] = []
    private(set) var unmatched: [String] = []

    init(conversations: ConversationsResponse) {
        self.conversations = conversations
    }

    func setPage(_ page: MessagesPage, for matchId: String) { pages[matchId] = page }
    func failNextSend(with error: any Error) { sendErrors.append(error) }

    func fetchConversations() async throws -> ConversationsResponse { conversations }

    func fetchMessages(_ matchId: String, before cursor: String?) async throws -> MessagesPage {
        pages[matchId] ?? MessagesPage(messages: [], nextCursor: nil)
    }

    private(set) var replyIds: [String?] = []
    private var reactionErrors: [any Error] = []
    func failNextReaction(with error: any Error) { reactionErrors.append(error) }

    func send(_ matchId: String, clientMessageId: UUID, text: String, replyToMessageId: String?) async throws -> ServerMessage {
        if !sendErrors.isEmpty { throw sendErrors.removeFirst() }
        sentIds.append(clientMessageId)
        replyIds.append(replyToMessageId)
        return ServerMessage(id: "s-\(sentIds.count)", text: text, fromMe: true, sentAt: .now, clientMessageId: clientMessageId)
    }

    func react(_ matchId: String, messageId: String, reaction: Tapback) async throws -> [MessageReaction] {
        if !reactionErrors.isEmpty { throw reactionErrors.removeFirst() }
        return [MessageReaction(reaction: reaction, fromMe: true)]
    }

    func markRead(_ matchId: String) async throws { readMatchIds.append(matchId) }
    func unmatch(_ matchId: String) async throws { unmatched.append(matchId) }
}

nonisolated extension ConversationsResponse {
    /// JSON round-trip, since the wire types only decode.
    static func make(newMatches: [(String, String)] = [], conversations: [(matchId: String, name: String, last: String, fromMe: Bool, unread: Int)] = []) -> ConversationsResponse {
        func person(_ name: String) -> String {
            #"{"userId":"u-\#(name)","displayName":"\#(name)","age":30,"gender":"man","bio":null,"photoUrl":null}"#
        }
        let new = newMatches.map { #"{"matchId":"\#($0.0)","matchedAt":"2026-11-29T10:00:00Z","person":\#(person($0.1))}"# }
        let convs = conversations.map {
            #"{"matchId":"\#($0.matchId)","person":\#(person($0.name)),"unreadCount":\#($0.unread),"lastMessage":{"id":"x-\#($0.matchId)","text":"\#($0.last)","fromMe":\#($0.fromMe),"sentAt":"2026-11-29T11:00:00Z","clientMessageId":null}}"#
        }
        let unread = conversations.map(\.unread).reduce(0, +)
        let json = #"{"newMatches":[\#(new.joined(separator: ","))],"conversations":[\#(convs.joined(separator: ","))],"totalUnread":\#(unread)}"#
        return try! JSONDecoder().decode(ConversationsResponse.self, from: Data(json.utf8))
    }
}
