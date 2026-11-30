import SwiftUI

/// A notification row. Likes: a 48 pt accent circle with a white heart, never a photo or name. Matches:
/// a 48 pt avatar and "You matched with {name}, {age}". Trailing: relative time (accent when
/// unread) and a 10 pt accent dot when unread. The title wraps to 2 lines.
struct NotificationRow: View {
    let item: NotificationRowItem

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            leading
            VStack(alignment: .leading, spacing: 2) {
                title
                    .font(.headline)
                    .foregroundStyle(Palette.labelPrimary)
                    .lineLimit(2)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Palette.labelSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .trailing, spacing: 6) {
                Text(MessageRow.time(date))
                    .font(.footnote)
                    .foregroundStyle(item.isUnread ? Palette.accent : Palette.labelSecondary)
                if item.isUnread {
                    Circle().fill(Palette.accent).frame(width: 10, height: 10)
                }
            }
        }
        .padding(.horizontal, Metrics.space16)
        .padding(.vertical, 12)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityValue(item.isUnread ? "New" : "")
    }

    @ViewBuilder
    private var leading: some View {
        switch item {
        case .likes:
            Image(systemName: "heart.fill")
                .font(.system(size: 18))
                .foregroundStyle(.white)
                .frame(width: 48, height: 48)
                .background(Palette.accent, in: .circle)
                .accessibilityHidden(true)
        case .match(_, _, let person, _, _):
            ProfilePhoto(url: person.photoUrl, initials: person.initials, cornerRadius: 24)
                .frame(width: 48, height: 48)
        }
    }

    @ViewBuilder
    private var title: some View {
        switch item {
        case .likes(let ids, _, _):
            if ids.count == 1 {
                Text("Someone likes you")
            } else {
                Text("^[\(ids.count) people](inflect: true) like you")
                    .contentTransition(.numericText(value: Double(ids.count)))
            }
        case .match(_, _, let person, _, _):
            Text("You matched with \(person.displayName), \(person.age)")
        }
    }

    private var subtitle: LocalizedStringKey {
        switch item {
        case .likes: "Keep exploring to find out who."
        case .match: "Say hello while it's fresh."
        }
    }

    private var date: Date {
        switch item {
        case .likes(_, let newest, _): newest
        case .match(_, _, _, let createdAt, _): createdAt
        }
    }
}
