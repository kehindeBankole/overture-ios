import SwiftUI

/// A 2-column grid tile (Saved, Your likes): 4:5 photo (radius 20), name and age
/// (Headline), and a caption such as "Saved today" or "Liked yesterday".
struct PersonGridTile: View {
    let person: PersonCard
    let caption: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ProfilePhoto(url: person.photoUrl, initials: person.initials, cornerRadius: 20)
                .aspectRatio(177.0 / 221.0, contentMode: .fit)
                .padding(.bottom, Metrics.space8)
            Text("\(person.displayName), \(person.age)")
                .font(.headline)
                .foregroundStyle(Palette.labelPrimary)
                .lineLimit(1)
            Text(caption)
                .font(.footnote)
                .foregroundStyle(Palette.labelSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    /// "today", "yesterday", "3 days ago"…
    static func relative(_ date: Date) -> String {
        if Calendar.current.isDateInToday(date) { return String(localized: "today") }
        return date.formatted(.relative(presentation: .named, unitsStyle: .wide))
    }
}
