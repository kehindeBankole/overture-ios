import SwiftUI

/// `Motion.press`: scale 0.97 while pressed, spring back on release. No scale under Reduce Motion.
struct PressScaleButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? Motion.pressScale : 1)
            .opacity(isEnabled ? 1 : 0.5)
            .animation(Motion.press, value: configuration.isPressed)
    }
}
