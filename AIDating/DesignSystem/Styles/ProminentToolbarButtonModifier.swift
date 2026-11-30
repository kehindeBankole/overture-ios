import SwiftUI

/// Toolbar confirm action (e.g. sheet "Done"): Liquid Glass prominent pill on iOS 26+,
/// a filled accent capsule on iOS 18–25 (glass fallback).
struct ProminentToolbarButtonModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content
                .buttonStyle(.glassProminent)
                .tint(Palette.accent)
        } else {
            // Glass fallback: a filled accent capsule, not bare bold text.
            content
                .fontWeight(.semibold)
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .tint(Palette.accent)
        }
    }
}

extension View {
    func prominentToolbarButton() -> some View { modifier(ProminentToolbarButtonModifier()) }
}
