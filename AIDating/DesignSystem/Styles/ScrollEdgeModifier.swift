import SwiftUI

/// Soft scroll-edge blur at the top and bottom on iOS 26+. Content
/// fades softly under the nav bar, the progress bar and the pinned buttons. No-op on iOS 18–25.
struct SoftScrollEdgesModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content.scrollEdgeEffectStyle(.soft, for: [.top, .bottom])
        } else {
            content
        }
    }
}

extension View {
    func softScrollEdges() -> some View { modifier(SoftScrollEdgesModifier()) }
}

/// For screens with a hero photo under a transparent nav bar: no blur over the photo
/// at the top, soft blur under the pinned buttons at the bottom. No-op on iOS 18–25.
struct HeroScrollEdgesModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content
                .scrollEdgeEffectHidden(true, for: .top)
                .scrollEdgeEffectStyle(.soft, for: .bottom)
        } else {
            content
        }
    }
}

extension View {
    func heroScrollEdges() -> some View { modifier(HeroScrollEdgesModifier()) }
}
