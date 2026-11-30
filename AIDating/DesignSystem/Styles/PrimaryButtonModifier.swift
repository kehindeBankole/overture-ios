import SwiftUI

/// Full-width 52 pt capsule prominent button.
/// Liquid Glass on iOS 26+, `.borderedProminent` on iOS 18–25.
struct PrimaryButtonModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content
                .buttonStyle(.glassProminent)
                .controlSize(.large)
                .buttonBorderShape(.capsule)
                .tint(Palette.accent)
        } else {
            content
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .buttonBorderShape(.capsule)
                .tint(Palette.accent)
        }
    }
}

struct SecondaryButtonModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .buttonStyle(.borderless)
            .controlSize(.large)
            .tint(Palette.accent)
    }
}

extension View {
    func primaryButtonStyle() -> some View { modifier(PrimaryButtonModifier()) }
    func secondaryButtonStyle() -> some View { modifier(SecondaryButtonModifier()) }
}
