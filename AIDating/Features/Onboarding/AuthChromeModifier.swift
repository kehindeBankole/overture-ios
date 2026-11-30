import SwiftUI

/// Nav chrome for the account screens: empty inline title, system back button only.
struct AuthChromeModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarRole(.editor)
            .glassBackButton()
            .softScrollEdges()
    }
}

extension View {
    func authChrome() -> some View { modifier(AuthChromeModifier()) }
}
