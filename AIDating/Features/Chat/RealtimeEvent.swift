import Foundation

/// Server → app events over the WebSocket (`{ "event": …, "data": … }`).
nonisolated enum RealtimeEvent: Sendable {
    case messageNew(matchId: String, message: ServerMessage)
    case unreadChanged(totalUnread: Int)
    case matchNew(matchId: String)
    case matchRemoved(matchId: String)
    case notificationNew(AppNotification, unreadCount: Int)
    case notificationsChanged(unreadCount: Int)
    /// Tapbacks changed on a message (`fromMe` from my side).
    case messageReaction(matchId: String, messageId: String, reactions: [MessageReaction])
    /// The other person started or stopped typing.
    case typing(matchId: String, isTyping: Bool)

    /// nil for events this version doesn't know (ignored).
    static func decode(_ data: Data) -> RealtimeEvent? {
        guard let envelope = try? JSONDecoder().decode(Envelope.self, from: data) else { return nil }
        let decoder = JSONDecoder()
        switch envelope.event {
        case "message.new":
            guard let payload = try? decoder.decode(MessageNew.self, from: envelope.data) else { return nil }
            return .messageNew(matchId: payload.matchId, message: payload.message)
        case "unread.changed":
            guard let payload = try? decoder.decode(UnreadChanged.self, from: envelope.data) else { return nil }
            return .unreadChanged(totalUnread: payload.totalUnread)
        case "match.new":
            guard let payload = try? decoder.decode(MatchRef.self, from: envelope.data) else { return nil }
            return .matchNew(matchId: payload.matchId)
        case "match.removed":
            guard let payload = try? decoder.decode(MatchRef.self, from: envelope.data) else { return nil }
            return .matchRemoved(matchId: payload.matchId)
        case "notification.new":
            guard let payload = try? decoder.decode(NotificationNew.self, from: envelope.data) else { return nil }
            return .notificationNew(payload.notification, unreadCount: payload.unreadCount)
        case "notifications.changed":
            guard let payload = try? decoder.decode(UnreadCount.self, from: envelope.data) else { return nil }
            return .notificationsChanged(unreadCount: payload.unreadCount)
        case "message.reaction":
            guard let payload = try? decoder.decode(ReactionChanged.self, from: envelope.data) else { return nil }
            return .messageReaction(matchId: payload.matchId, messageId: payload.messageId, reactions: MessageReaction.decodeList(payload.reactions))
        case "typing":
            guard let payload = try? decoder.decode(Typing.self, from: envelope.data) else { return nil }
            return .typing(matchId: payload.matchId, isTyping: payload.isTyping)
        default:
            return nil
        }
    }

    /// Keeps `data` as raw JSON so each event decodes its own shape.
    private struct Envelope: Decodable {
        let event: String
        let data: Data

        private enum CodingKeys: String, CodingKey { case event, data }

        init(from decoder: any Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            event = try c.decode(String.self, forKey: .event)
            data = try JSONSerialization.data(withJSONObject: c.decode(AnyJSON.self, forKey: .data).value)
        }
    }

    private struct MessageNew: Decodable { let matchId: String; let message: ServerMessage }
    private struct UnreadChanged: Decodable { let totalUnread: Int }
    private struct MatchRef: Decodable { let matchId: String }
    private struct NotificationNew: Decodable { let notification: AppNotification; let unreadCount: Int }
    private struct UnreadCount: Decodable { let unreadCount: Int }
    private struct ReactionChanged: Decodable { let matchId: String; let messageId: String; let reactions: [MessageReaction.LossyReaction] }
    private struct Typing: Decodable { let matchId: String; let isTyping: Bool }
}

/// Any JSON value, to re-serialize an event's `data`.
private nonisolated struct AnyJSON: Decodable {
    let value: Any

    init(from decoder: any Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { value = NSNull() }
        else if let v = try? c.decode(Bool.self) { value = v }
        else if let v = try? c.decode(Double.self) { value = v }
        else if let v = try? c.decode(String.self) { value = v }
        else if let v = try? c.decode([AnyJSON].self) { value = v.map(\.value) }
        else if let v = try? c.decode([String: AnyJSON].self) { value = v.mapValues(\.value) }
        else { throw DecodingError.dataCorruptedError(in: c, debugDescription: "Unsupported JSON") }
    }
}
