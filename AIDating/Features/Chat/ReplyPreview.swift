/// The message a reply quotes: the first 100 characters. nil on the wire when the
/// message isn't a reply or the original is gone.
nonisolated struct ReplyPreview: Hashable, Sendable, Decodable {
    let messageId: String
    let fromMe: Bool
    let text: String
}
