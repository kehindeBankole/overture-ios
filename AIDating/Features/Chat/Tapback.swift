/// iMessage-style tapbacks. One per person per message; sending the same one again
/// removes it. Raw values are the server's.
nonisolated enum Tapback: String, CaseIterable, Codable, Hashable, Sendable {
    case heart
    case thumbsUp = "thumbs_up"
    case thumbsDown = "thumbs_down"
    case haha
    case emphasis
    case question

    /// SF Symbol, or nil for the "HA HA" text glyph.
    var systemImage: String? {
        switch self {
        case .heart: "heart.fill"
        case .thumbsUp: "hand.thumbsup.fill"
        case .thumbsDown: "hand.thumbsdown.fill"
        case .haha: nil
        case .emphasis: "exclamationmark.2"
        case .question: "questionmark"
        }
    }

    var accessibilityName: String {
        switch self {
        case .heart: String(localized: "Love")
        case .thumbsUp: String(localized: "Like")
        case .thumbsDown: String(localized: "Dislike")
        case .haha: String(localized: "Ha ha")
        case .emphasis: String(localized: "Emphasize")
        case .question: String(localized: "Question")
        }
    }
}
