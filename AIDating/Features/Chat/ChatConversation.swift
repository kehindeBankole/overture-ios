import Foundation

/// A Messages row: a match with at least one message.
nonisolated struct ChatConversation: Identifiable, Hashable, Sendable {
    let matchId: String
    let person: PersonCard
    var lastMessage: ChatMessage
    var unreadCount: Int

    var id: String { matchId }

    /// The match, for opening the chat. The server doesn't send `matchedAt` here.
    var match: Match {
        Match(matchId: matchId, source: .discover, matchedAt: .distantPast, person: person)
    }
}
