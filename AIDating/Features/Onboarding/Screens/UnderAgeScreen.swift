import SwiftUI

/// Under-18 block. Calm cross-fade in, one `.error` haptic, no shake.
struct UnderAgeScreen: View {
    let onClose: () -> Void
    @Environment(\.openURL) private var openURL
    @State private var appeared = false

    private let supportURL = AppLinks.support

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.space8) {
                Image(systemName: "hourglass")
                    .font(.title)
                    .foregroundStyle(Palette.accentMuted)
                    .frame(width: 72, height: 72)
                    .background(Palette.accentMuted.opacity(0.18), in: .circle)
                    .accessibilityHidden(true)
                    .padding(.bottom, Metrics.space16)

                Text("We'll be here when you're 18.")
                    .font(.editorialLargeTitle)
                    .foregroundStyle(Palette.labelPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("You need to be 18 or older to use this app. This keeps everyone here safe.")
                    .font(.body)
                    .foregroundStyle(Palette.labelSecondary)
                if supportURL != nil {
                    Text("If you entered the wrong date, contact support and we will help.")
                        .font(.footnote)
                        .foregroundStyle(Palette.labelSecondary)
                        .padding(.top, Metrics.space8)
                }
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, Metrics.marginSide)
            .containerRelativeFrame(.vertical, alignment: .center) { length, _ in length * 0.8 }
        }
        .background(Palette.background)
        .bottomActions {
            PrimaryButton(title: "Close", action: onClose)
            if let supportURL {
                SecondaryButton(title: "Contact support") { openURL(supportURL) }
            }
        }
        .sensoryFeedback(.error, trigger: appeared)
        .onAppear { appeared = true }
    }
}

#Preview {
    UnderAgeScreen {}
}
