/// Chat parts that depend on backend features. Flip one off to hide it.
nonisolated enum ChatFeatures {
    /// Tapback bar and badges.
    static let tapbacks = true
    /// Reply in the long-press menu, the quote bar and quoted bubbles.
    static let replies = true
    /// "…" typing bubble, and sending my typing state.
    static let typingIndicator = true
    /// Report message / Report or block. Off until the backend has reporting, so no control
    /// shows that does nothing.
    static let reporting = false
}
