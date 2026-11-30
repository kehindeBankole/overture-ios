import SwiftUI

/// For a tab's root screen that pushes a full-screen detail which hides the tab bar.
/// Without this, the tab bar popped back in abruptly at the end of the zoom, and could stay
/// hidden after an interrupted swipe back. The root owns the visibility instead: hidden while
/// the detail is up, then slid back in once the photo has landed.
struct TabBarAfterDetailModifier: ViewModifier {
    let isDetailShown: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isVisible = true
    @State private var revealTask: Task<Void, Never>?

    func body(content: Content) -> some View {
        content
            .toolbarVisibility(isVisible ? .visible : .hidden, for: .tabBar)
            .onChange(of: isDetailShown) { _, shown in
                revealTask?.cancel()
                if shown {
                    isVisible = false
                } else {
                    revealTask = Task {
                        // Let the zoom finish (about 350 ms) before the bar comes back.
                        try? await Task.sleep(for: .milliseconds(reduceMotion ? 0 : 350))
                        guard !Task.isCancelled else { return }
                        withAnimation(Motion.reduced(Motion.standard, reduceMotion)) { isVisible = true }
                    }
                }
            }
            .onAppear {
                // Back on top without a pending reveal (e.g. after an interrupted gesture).
                if !isDetailShown, !isVisible, revealTask == nil {
                    withAnimation(Motion.standard) { isVisible = true }
                }
            }
    }
}

extension View {
    func tabBarAfterDetail(isDetailShown: Bool) -> some View {
        modifier(TabBarAfterDetailModifier(isDetailShown: isDetailShown))
    }
}
