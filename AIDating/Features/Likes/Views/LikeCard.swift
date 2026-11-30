import SwiftUI

/// A Your likes card: the photo with name/age and area on a bottom gradient
/// (Discover-card style) and a glass time chip top-left ("Liked today", "Yesterday"…).
struct LikeCard: View {
    let item: LikedPerson
    var isFeatured = false

    private var cornerRadius: CGFloat { isFeatured ? Metrics.radiusCell : 22 }

    var body: some View {
        ProfilePhoto(url: item.person.photoUrl, initials: item.person.initials, cornerRadius: cornerRadius)
            .overlay {
                PhotoNameOverlay(
                    person: item.person,
                    nameFont: isFeatured ? .system(.title, design: .serif) : .title3,
                    areaFont: isFeatured ? .subheadline : .footnote,
                    inset: isFeatured ? 20 : 14,
                    gradientFraction: isFeatured ? 0.45 : 0.45
                )
                .clipShape(.rect(cornerRadius: cornerRadius))
            }
            .overlay(alignment: .topLeading) {
                Text(chipText)
                    .font(.footnote)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .glassOrFill(in: .capsule, context: .photo)
                    .padding(12)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Self.accessibilityLabel(item, chip: chipText))
    }

    /// "Liked today" on the featured card; "Yesterday", "3 days ago" on the others.
    private var chipText: String {
        if Calendar.current.isDateInToday(item.likedAt) {
            return isFeatured ? String(localized: "Liked today") : String(localized: "Today")
        }
        if Calendar.current.isDateInYesterday(item.likedAt) { return String(localized: "Yesterday") }
        return item.likedAt.formatted(.relative(presentation: .named, unitsStyle: .wide)).capitalizedFirst
    }

    static func accessibilityLabel(_ item: LikedPerson, chip: String) -> String {
        [item.person.displayName, String(item.person.age), ProfileDetails.present(item.person.details.area), chip]
            .compactMap { $0 }
            .joined(separator: ", ")
    }
}

private extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
