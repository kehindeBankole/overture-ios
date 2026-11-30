import SwiftUI

/// iMessage-style chat motion. Sent bubbles are springier than received ones;
/// only scale and offset move (never the frame, which would reflow the text).
enum ChatMotion {
    /// A sent bubble rising from the composer: quick, a touch of overshoot.
    static let send = Animation.spring(response: 0.35, dampingFraction: 0.7)
    /// A received bubble settling: a little heavier, no visible bounce.
    static let receive = Animation.spring(response: 0.4, dampingFraction: 0.85)
    /// Touch-down dip on a bubble before the long-press menu.
    static let press = Animation.spring(response: 0.25, dampingFraction: 0.7)
    static let pressScale: CGFloat = 0.97
    /// The bubble lifting and the tapback bar / menu popping from the bubble's corner.
    static let pop = Animation.spring(response: 0.32, dampingFraction: 0.68)
    /// Each tapback icon follows the one before by this much.
    static let tapbackStagger: Double = 0.025
    /// Closing the long-press layer: no bounce, so the bubble lands cleanly.
    static let close = Animation.spring(response: 0.28, dampingFraction: 0.9)
    /// Swipe-for-times release: carries the finger's speed.
    static let swipeRelease = Animation.interpolatingSpring(stiffness: 300, damping: 30)
}
