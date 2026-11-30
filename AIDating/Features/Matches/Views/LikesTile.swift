import SwiftUI

/// "Your likes" tile, first in the new-matches carousel: the newest liked photo under an accent veil
/// at 82 %, a white heart, the count in serif Title and "Your likes". Opens Your likes.
struct LikesTile: View {
    let count: Int
    let newest: PersonCard?

    var body: some View {
        ProfilePhoto(url: newest?.photoUrl, initials: "", cornerRadius: 18)
            .frame(width: NewMatchCard.size.width, height: NewMatchCard.size.height)
            .overlay { Palette.accent.opacity(0.82).clipShape(.rect(cornerRadius: 18)) }
            .overlay(alignment: .topLeading) {
                Image(systemName: "heart.fill")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .padding(10)
            }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(count, format: .number)
                        .font(.system(.title, design: .serif))
                    Text("Your likes")
                        .font(.footnote)
                }
                .foregroundStyle(.white)
                .padding(10)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Your likes, \(count)")
            .accessibilityHint("People you liked who haven't liked you back yet.")
    }
}
