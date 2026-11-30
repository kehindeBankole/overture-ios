import SwiftUI

/// Back button for pushed screens. iOS 26+: the system Liquid Glass back button, unchanged.
/// iOS 18–25: the system button can't be restyled, so it is hidden and replaced with
/// `FallbackBackButton`. Hiding the system button turns off the edge-swipe back gesture;
/// `swipeBackEnabled()` turns it back on.
struct GlassBackButtonModifier: ViewModifier {
    let context: GlassContext
    let isVisible: Bool

    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content.navigationBarBackButtonHidden(!isVisible)
        } else {
            content
                .navigationBarBackButtonHidden(true)
                .swipeBackEnabled()
                .swipeBackDisabled(!isVisible)
                .toolbar {
                    if isVisible {
                        ToolbarItem(placement: .topBarLeading) {
                            FallbackBackButton(context: context)
                        }
                    }
                }
        }
    }
}

extension View {
    func glassBackButton(context: GlassContext = .background, isVisible: Bool = true) -> some View {
        modifier(GlassBackButtonModifier(context: context, isVisible: isVisible))
    }
}
