import SwiftUI

/// Splash. Always dark: full-bleed photo under a 30 % black scrim, the
/// "Overture" wordmark with its tagline, top of the wordmark at ~22 % of the screen height.
/// Fades in over 200 ms (ease-out); no fade under Reduce Motion.
struct SplashView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isVisible = false
    @State private var screenHeight: CGFloat = 0

    var body: some View {
        Color("SplashBackground")
            .overlay {
                // TODO: placeholder photo. Replace with a licensed one before release.
                Image("splashPhoto")
                    .resizable()
                    .scaledToFill()
                    .accessibilityHidden(true)
            }
            .overlay {
                Color.black.opacity(0.3)
                    .accessibilityHidden(true)
            }
            .clipped()
            .overlay(alignment: .top) {
                VStack(spacing: Metrics.space8) {
                    Text(AppBrand.name)
                        .font(.system(size: 48, design: .serif))
                        .foregroundStyle(.white)
                    Text("Dating, with intention.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                }
                .multilineTextAlignment(.center)
                .padding(.horizontal, Metrics.marginSide)
                .padding(.top, screenHeight * 0.22)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(AppBrand.name)
                .accessibilityAddTraits(.isHeader)
            }
            .ignoresSafeArea()
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { screenHeight = $0 }
            .opacity(isVisible ? 1 : 0)
            .onAppear {
                if reduceMotion {
                    isVisible = true
                } else {
                    withAnimation(.easeOut(duration: 0.2)) { isVisible = true }
                }
            }
    }
}

#Preview {
    SplashView()
}
