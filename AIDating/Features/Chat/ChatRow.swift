import Foundation

/// One message as the transcript lays it out.
nonisolated struct ChatRow: Identifiable, Hashable, Sendable {
    let message: ChatMessage
    /// A centered time header above this message ("Today 6:40 PM").
    let timestamp: Date?
    /// First in its group: 8 pt above it, 2 pt otherwise.
    let isGroupStart: Bool
    /// Last in its group: only this bubble has the tail.
    let hasTail: Bool
    /// Your newest message: "Sent" goes under it.
    let isMyLast: Bool

    var id: String { message.id }
}
