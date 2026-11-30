import SwiftUI

/// A custom bar pinned to the top or bottom (e.g. Pass/Like). On iOS 26+ it is a
/// `safeAreaBar`, so scroll views get the system soft scroll-edge blur under it.
/// On iOS 18–25 it is a plain `safeAreaInset`.
struct EdgeBarModifier<Bar: View>: ViewModifier {
    let edge: VerticalEdge
    let bar: Bar

    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content.safeAreaBar(edge: edge, spacing: 0) { bar }
        } else {
            content.safeAreaInset(edge: edge, spacing: 0) { bar }
        }
    }
}

extension View {
    func edgeBar<Bar: View>(_ edge: VerticalEdge, @ViewBuilder bar: () -> Bar) -> some View {
        modifier(EdgeBarModifier(edge: edge, bar: bar()))
    }
}
