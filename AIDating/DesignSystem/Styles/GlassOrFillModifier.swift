import SwiftUI

/// Where a glass control sits, which decides its fallback before iOS 26.
enum GlassContext {
    /// On the page background: solid fillSecondary, labelPrimary content.
    case background
    /// Over a photo: ultra-thin material in a dark environment with black at 35 %, white content.
    case photo
}

/// Liquid Glass on iOS 26+, a fallback fill before that. A glass control never falls back
/// to a bare symbol or plain text. For controls only, never decorative backgrounds.
struct GlassOrFillModifier<S: Shape>: ViewModifier {
    let shape: S
    let context: GlassContext
    let interactive: Bool

    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content.glassEffect(interactive ? .regular.interactive() : .regular, in: shape)
        } else {
            switch context {
            case .background:
                content.background(Palette.fillSecondary, in: shape)
            case .photo:
                content
                    .foregroundStyle(.white)
                    .background {
                        ZStack {
                            shape.fill(.ultraThinMaterial)
                            shape.fill(.black.opacity(0.35))
                        }
                        .environment(\.colorScheme, .dark)
                    }
            }
        }
    }
}

extension View {
    func glassOrFill<S: Shape>(in shape: S, context: GlassContext = .background, interactive: Bool = false) -> some View {
        modifier(GlassOrFillModifier(shape: shape, context: context, interactive: interactive))
    }
}
