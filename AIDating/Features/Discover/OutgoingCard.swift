import Foundation

/// A profile that was just liked, passed or saved, animating away on its own layer.
nonisolated struct OutgoingCard: Identifiable, Equatable, Sendable {
    enum Style: Equatable, Sendable {
        /// Flies off at release speed, rotating to 12° (`.spring(duration: 0.3, bounce: 0)`).
        case swipe
        /// Like/Pass buttons: the same fly-off, shorter (160 pt, 180 ms) and fading.
        case button
        /// Save: shrinks to 0.15 and flies into the toolbar bookmark, fading
        /// (`.snappy(duration: 0.2)`). `target` is the offset from the photo's center.
        case save(target: CGSize)
        /// Reduce Motion: a 150 ms cross-fade in place.
        case fade
    }

    let id = UUID()
    let person: PersonCard
    let decision: SwipeDecision
    /// Where the drag left it.
    let startX: CGFloat
    var startY: CGFloat = 0
    let indicator: SwipeIndicator?
    let style: Style
}
