/// Like (swipe right), Pass (swipe left) or Save for later (swipe up). A pass comes back
/// after 30 days; a like never does; a saved person waits in Saved, privately.
nonisolated enum SwipeDecision: String, Hashable, Sendable {
    case like
    case pass
    case save
}
