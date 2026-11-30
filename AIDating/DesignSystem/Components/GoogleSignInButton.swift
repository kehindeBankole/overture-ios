import SwiftUI

/// Google sign-in, styled to sit next to the system `SignInWithAppleButton`.
struct GoogleSignInButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Metrics.space8) {
                // Official Google "G" (developers.google.com/identity/branding-guidelines).
                Image("googleG")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 18, height: 18)
                    .accessibilityHidden(true)
                Text("Continue with Google")
                    .font(.headline)
                    .foregroundStyle(Palette.labelPrimary)
            }
            .frame(maxWidth: .infinity, minHeight: Metrics.buttonHeight)
            .background(Palette.surface, in: .capsule)
            .overlay {
                Capsule().strokeBorder(Palette.separator, lineWidth: 1)
            }
            .contentShape(.capsule)
        }
        .buttonStyle(PressScaleButtonStyle())
    }
}
