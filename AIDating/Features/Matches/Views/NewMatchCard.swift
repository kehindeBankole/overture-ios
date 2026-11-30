import SwiftUI

/// New-match carousel card: 104×140, radius 18, photo with a bottom gradient and
/// the first name in white. An accent dot (2 pt white ring) while the chat hasn't been opened.
struct NewMatchCard: View {
    let match: Match
    let isUnopened: Bool

    static let size = CGSize(width: 104, height: 140)

    var body: some View {
        ProfilePhoto(url: match.person.photoUrl, initials: match.person.initials, cornerRadius: 18)
            .frame(width: Self.size.width, height: Self.size.height)
            .overlay {
                PhotoNameOverlay(person: match.person, nameFont: .subheadline.weight(.semibold), areaFont: .caption, inset: 10, gradientFraction: 0.5, showsAge: false, showsArea: false)
                    .clipShape(.rect(cornerRadius: 18))
            }
            .overlay(alignment: .topTrailing) {
                if isUnopened {
                    Circle()
                        .fill(Palette.accent)
                        .frame(width: 12, height: 12)
                        .overlay(Circle().stroke(.white, lineWidth: 2))
                        .padding(8)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(isUnopened ? "\(match.person.displayName), new match, not opened yet" : "\(match.person.displayName), new match")
            .accessibilityHint("Opens your chat.")
    }
}
