import SwiftUI

struct ShakeEffect: GeometryEffect {
    var travel: CGFloat = 6
    var shakes: CGFloat = 3
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        let x = travel * sin(animatableData * .pi * 2 * shakes)
        return ProjectionTransform(CGAffineTransform(translationX: x, y: 0))
    }
}

struct ShakeOnErrorModifier: ViewModifier {
    let trigger: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .modifier(ShakeEffect(animatableData: reduceMotion ? 0 : CGFloat(trigger)))
            .animation(reduceMotion ? nil : .easeOut(duration: 0.35), value: trigger)
            .sensoryFeedback(.error, trigger: trigger)
    }
}

extension View {
    /// Shakes and plays `.error` each time `trigger` changes. No shake under Reduce Motion.
    func shakeOnError(trigger: Int) -> some View { modifier(ShakeOnErrorModifier(trigger: trigger)) }
}
