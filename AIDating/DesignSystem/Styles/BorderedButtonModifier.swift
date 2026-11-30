import SwiftUI

/// Full-width 52 pt capsule secondary button with a fill (e.g. Pass).
/// Liquid Glass on iOS 26+, `.bordered` on iOS 18–25.
struct BorderedButtonModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content
                .buttonStyle(.glass)
                .controlSize(.large)
                .buttonBorderShape(.capsule)
                .tint(Palette.labelPrimary)
        } else {
            content
                .buttonStyle(.bordered)
                .controlSize(.large)
                .buttonBorderShape(.capsule)
                .tint(Palette.labelPrimary)
        }
    }
}

extension View {
    func borderedButtonStyle() -> some View { modifier(BorderedButtonModifier()) }
}
