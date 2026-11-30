import SwiftUI

/// Name and age, gender (only when shown), photo, About.
/// The full profile screen shows its own hero photo, so it passes `showsPhoto: false`.
/// `interestedIn` is never shown. Other people's age comes from the API.
struct ProfileSummaryView: View {
    let person: PersonCard
    /// Glass circle on the photo while dragging (heart for Like, xmark for Pass).
    var indicator: SwipeIndicator?
    var showsPhoto = true
    /// My Profile: parts to flash after a save, and a counter that fires the flash.
    var highlighted: Set<ProfileField> = []
    var highlightID = 0

    @ScaledMetric(relativeTo: .largeTitle) private var photoHeight: CGFloat = 400

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.space24) {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(person.displayName), \(person.age)")
                    .font(.editorialLargeTitle)
                    .foregroundStyle(Palette.labelPrimary)
                if let gender = person.gender {
                    Text(gender.identityLabel)
                        .font(.subheadline)
                        .foregroundStyle(Palette.labelSecondary)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            .flashHighlight(isActive: !highlighted.isDisjoint(with: [.name, .gender]), trigger: highlightID)

            if showsPhoto {
                ProfilePhoto(url: person.photoUrl, initials: person.initials)
                    .frame(height: min(photoHeight, 520))
                    .overlay {
                        if let indicator {
                            SwipeIndicatorView(indicator: indicator)
                        }
                    }
                    .flashHighlight(isActive: highlighted.contains(.photo), trigger: highlightID)
            }

            if let bio = person.bio, !bio.isEmpty {
                Divider()
                    .overlay(Palette.separator)
                VStack(alignment: .leading, spacing: Metrics.space8) {
                    Text("About")
                        .font(.footnote)
                        .foregroundStyle(Palette.labelSecondary)
                    Text(bio)
                        .font(.title3)
                        .foregroundStyle(Palette.labelPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
                .flashHighlight(isActive: highlighted.contains(.bio), trigger: highlightID)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
