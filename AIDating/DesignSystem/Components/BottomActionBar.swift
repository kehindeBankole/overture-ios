import SwiftUI

/// Pins primary actions above the home indicator with 16 pt side margins.
struct BottomActionBar<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: Metrics.space8) {
            content
        }
        .padding(.horizontal, Metrics.marginSide)
        .padding(.bottom, Metrics.space8)
    }
}

extension View {
    /// Adds a `BottomActionBar` as a bottom safe-area inset.
    func bottomActions<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        safeAreaInset(edge: .bottom) {
            BottomActionBar(content: content)
        }
    }
}
