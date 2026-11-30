import SwiftUI

/// Toolbar text or icon buttons (Skip, Cancel, Edit, the gear). iOS 26+: system glass.
/// iOS 18–25: a filled fillSecondary pill or circle instead of plain text (glass fallback).
struct GlassToolbarButtonModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content
        } else {
            content
                .buttonStyle(FilledPillButtonStyle())
        }
    }
}

/// The pre-26 fill for a toolbar button: label in labelPrimary on a fillSecondary capsule,
/// at least 44 × 36 pt, with `Motion.press`.
private struct FilledPillButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body)
            .foregroundStyle(Palette.labelPrimary)
            .padding(.horizontal, 14)
            .frame(minWidth: 36, minHeight: 36)
            .background(Palette.fillSecondary, in: .capsule)
            .contentShape(.capsule)
            .scaleEffect(configuration.isPressed && !reduceMotion ? Motion.pressScale : 1)
            .opacity(isEnabled ? 1 : 0.5)
            .animation(Motion.press, value: configuration.isPressed)
    }
}

extension View {
    func glassToolbarButton() -> some View { modifier(GlassToolbarButtonModifier()) }
}
