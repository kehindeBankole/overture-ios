import SwiftUI

/// Under Reduce Motion, movement becomes a 150 ms cross-fade; use `reduced(_:)`.
enum Motion {
    static let press = Animation.snappy(duration: 0.15)
    static let quick = Animation.snappy(duration: 0.2)
    static let standard = Animation.smooth(duration: 0.3)
    static let gentle = Animation.smooth(duration: 0.45)
    static let gesture = Animation.spring(duration: 0.35, bounce: 0.15)
    static let crossFade = Animation.easeOut(duration: 0.15)
    static let staggerStep: Double = 0.04
    static let pressScale: CGFloat = 0.97

    /// Returns the cross-fade animation when Reduce Motion is on.
    static func reduced(_ animation: Animation, _ reduceMotion: Bool) -> Animation {
        reduceMotion ? crossFade : animation
    }
}

