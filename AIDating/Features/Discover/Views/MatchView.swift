import SwiftUI

/// "It's a match" screen. Two portrait photos overlap by 16 pt, tilted −4° (yours) and +4°
/// (theirs, in front). They slide in 40 pt from their sides and settle into the tilt; the title
/// and line fade up 8 pt 120 ms later. Reduce Motion: cross-fade only.
///
/// Shown as a full-screen layer over the tab bar (see `MainTabView`) that fades in over
/// 450 ms, because a `fullScreenCover` can only slide up.
struct MatchView: View {
    let match: DiscoverMatch
    /// Your own first name, for your initials until photos exist.
    let myName: String
    let onSayHello: () -> Void
    let onKeepExploring: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var titleFocused: Bool
    @State private var photosIn = false
    @State private var textIn = false
    @State private var landed = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: Metrics.space24)
                .frame(maxHeight: 174)

            photos

            VStack(spacing: Metrics.space8) {
                Text("It's a match")
                    .font(.editorialLargeTitle)
                    .foregroundStyle(Palette.labelPrimary)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($titleFocused)
                Text("You and \(match.person.displayName) liked each other.")
                    .font(.body)
                    .foregroundStyle(Palette.labelSecondary)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, Metrics.marginSide)
            .padding(.top, 52)
            .opacity(textIn ? 1 : 0)
            .offset(y: textIn || reduceMotion ? 0 : 8)

            Spacer(minLength: Metrics.space24)

            VStack(spacing: 12) {
                PrimaryButton(title: "Say hello", action: onSayHello)
                SecondaryButton(title: "Keep exploring", action: onKeepExploring)
            }
            .padding(.horizontal, Metrics.marginSide)
            .padding(.bottom, Metrics.space8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.background.ignoresSafeArea())
        // VoiceOver stays inside the match screen, not on Discover underneath.
        .accessibilityAddTraits(.isModal)
        .sensoryFeedback(.success, trigger: landed) { _, new in new }
        .task { await play() }
    }

    private var photos: some View {
        HStack(spacing: -16) {
            MatchPhoto(url: nil, initials: initials(of: myName))
                .rotationEffect(.degrees(photosIn || reduceMotion ? -4 : 0))
                .offset(x: photosIn || reduceMotion ? 0 : -40)
            // Theirs is in front (later in the stack).
            MatchPhoto(url: match.person.photoUrl, initials: match.person.initials)
                .rotationEffect(.degrees(photosIn || reduceMotion ? 4 : 0))
                .offset(x: photosIn || reduceMotion ? 0 : 40)
        }
        .opacity(photosIn ? 1 : 0)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Your photo and \(match.person.displayName)'s photo")
    }

    private func play() async {
        let animation = Motion.reduced(Motion.gentle, reduceMotion)
        withAnimation(animation) { photosIn = true } completion: { landed = true }
        try? await Task.sleep(for: .milliseconds(120))
        withAnimation(animation) { textIn = true }
        titleFocused = true
    }

    private func initials(of name: String) -> String {
        name.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined().uppercased()
    }
}

/// A 168×224 portrait photo, radius 20; serif initials on fillSecondary until photos exist.
private struct MatchPhoto: View {
    let url: URL?
    let initials: String

    var body: some View {
        ProfilePhoto(url: url, initials: initials, cornerRadius: 20)
            .frame(width: 168, height: 224)
    }
}
