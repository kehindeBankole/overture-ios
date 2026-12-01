import SwiftUI

/// 44 pt avatar (or initials), name, "Blocked {date}", and a small Unblock capsule.
struct BlockedPersonRow: View {
    let item: BlockedPerson
    let onUnblock: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ProfilePhoto(url: item.person.photoUrl, initials: item.person.initials, cornerRadius: 22)
                .frame(width: 44, height: 44)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.person.displayName)
                    .font(.headline)
                    .foregroundStyle(Palette.labelPrimary)
                Text("Blocked \(Self.when(item.blockedAt))")
                    .font(.footnote)
                    .foregroundStyle(Palette.labelSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button("Unblock", action: onUnblock)
                .font(.subheadline)
                .foregroundStyle(Palette.labelPrimary)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(Palette.fillSecondary, in: .capsule)
                .buttonStyle(PressScaleButtonStyle())
                .accessibilityLabel("Unblock \(item.person.displayName)")
        }
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }

    /// Relative within a week ("2 days ago"), otherwise the day ("3 Nov").
    static func when(_ date: Date, now: Date = .now, calendar: Calendar = .current) -> String {
        // Counted in calendar days, not hours: "yesterday" at 1 a.m. is still yesterday.
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now)).day ?? 0
        switch days {
        case ...0: return String(localized: "today")
        case 1: return String(localized: "yesterday")
        case 2..<7: return String(AttributedString(localized: "^[\(days) day](inflect: true) ago").characters)
        default: return date.formatted(.dateTime.day().month(.abbreviated))
        }
    }
}
