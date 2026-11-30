import Foundation

/// One chat bubble. `clientMessageId` is made once per message I send and reused on every
/// retry, so the server stores it once; incoming messages have none.
nonisolated struct ChatMessage: Identifiable, Hashable, Sendable {
    enum Status: Hashable, Sendable {
        case sending
        case sent
        /// "Not sent. Tap to try again." Retries reuse `clientMessageId`.
        case failed
    }

    /// The server's id once known.
    var serverId: String?
    let clientMessageId: UUID?
    let text: String
    let fromMe: Bool
    let sentAt: Date
    var status: Status
    var replyTo: ReplyPreview?
    var reactions: [MessageReaction]

    /// Stable across the optimistic → confirmed swap: mine by client id, theirs by server id.
    var id: String { clientMessageId?.uuidString ?? serverId ?? "" }

    init(serverId: String? = nil, clientMessageId: UUID?, text: String, fromMe: Bool, sentAt: Date, status: Status,
         replyTo: ReplyPreview? = nil, reactions: [MessageReaction] = []) {
        self.replyTo = replyTo
        self.reactions = reactions
        self.serverId = serverId
        self.clientMessageId = clientMessageId
        self.text = text
        self.fromMe = fromMe
        self.sentAt = sentAt
        self.status = status
    }

    init(_ message: ServerMessage) {
        self.init(serverId: message.id, clientMessageId: message.clientMessageId, text: message.text,
                  fromMe: message.fromMe, sentAt: message.sentAt, status: .sent,
                  replyTo: message.replyTo, reactions: message.reactions)
    }
}
