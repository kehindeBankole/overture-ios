import SwiftUI

/// New-match avatar: 72 pt circle, first name below.
struct HomeMatchAvatar: View {
    let person: PersonCard

    var body: some View {
        VStack(spacing: 6) {
            ProfilePhoto(url: person.photoUrl, initials: person.initials, cornerRadius: 36)
                .frame(width: 72, height: 72)
            Text(person.displayName)
                .font(.subheadline)
                .foregroundStyle(Palette.labelPrimary)
                .lineLimit(1)
                .frame(maxWidth: 80)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(person.displayName)
        .accessibilityHint("Opens your chat")
    }
}
