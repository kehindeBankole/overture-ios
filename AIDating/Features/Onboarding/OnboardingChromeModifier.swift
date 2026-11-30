import SwiftUI

/// Shared onboarding chrome: inline empty nav title with the glass back button (filled before iOS 26),
/// soft scroll edges and the warm background.
struct OnboardingChromeModifier: ViewModifier {
    var showsBackButton = true

    func body(content: Content) -> some View {
        content
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarRole(.editor)
            .glassBackButton(isVisible: showsBackButton)
            // Keep the nav bar even without a back button, so content starts at the same y.
            .toolbarVisibility(.visible, for: .navigationBar)
            .background(Palette.background)
            .softScrollEdges()
    }
}

extension View {
    func onboardingChrome(showsBackButton: Bool = true) -> some View {
        modifier(OnboardingChromeModifier(showsBackButton: showsBackButton))
    }
}
