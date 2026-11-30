import SwiftUI

/// Appear animation: fade up 8 pt with `Motion.staggerStep` (40 ms per index, max 5 items).
/// Under Reduce Motion it becomes a plain cross-fade.
struct FadeUpModifier: ViewModifier {
    let isVisible: Bool
    let index: Int
    var baseDelay: Double = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(isVisible ? 1 : 0)
            .offset(y: isVisible || reduceMotion ? 0 : 8)
            .animation(
                reduceMotion
                    ? Motion.crossFade
                    : Motion.standard.delay(baseDelay + Double(min(index, 4)) * Motion.staggerStep),
                value: isVisible
            )
    }
}

extension View {
    func fadeUp(isVisible: Bool, index: Int, baseDelay: Double = 0) -> some View {
        modifier(FadeUpModifier(isVisible: isVisible, index: index, baseDelay: baseDelay))
    }
}
