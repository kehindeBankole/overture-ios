import SwiftUI

/// New-match intro: 96 pt photo, "You matched with {name}" (serif Title 1),
/// "Today · Only the two of you can see this chat.", then up to 3 starters.
struct ChatIntroView: View {
    let person: PersonCard
    let matchedAt: Date
    let starters: [String]
    let onStarter: (String) -> Void

    var body: some View {
        VStack(spacing: Metrics.space8) {
            ProfilePhoto(url: person.photoUrl, initials: person.initials, cornerRadius: 48)
                .frame(width: 96, height: 96)
                .padding(.bottom, Metrics.space8)
            Text("You matched with \(person.displayName)")
                .font(.editorialTitle)
                .foregroundStyle(Palette.labelPrimary)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            Text("\(Self.day(matchedAt)) · Only the two of you can see this chat.")
                .font(.footnote)
                .foregroundStyle(Palette.labelSecondary)
                .multilineTextAlignment(.center)

            if !starters.isEmpty {
                VStack(alignment: .leading, spacing: Metrics.space8) {
                    Text("Start with something from their profile")
                        .font(.footnote)
                        .foregroundStyle(Palette.labelSecondary)
                        .padding(.top, Metrics.space24)
                    ForEach(starters, id: \.self) { starter in
                        Button { onStarter(starter) } label: {
                            Text(starter)
                                .font(.body)
                                .foregroundStyle(Palette.labelPrimary)
                                .multilineTextAlignment(.leading)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .background(Palette.surface, in: .rect(cornerRadius: 20))
                        }
                        .buttonStyle(PressScaleButtonStyle())
                        .accessibilityHint("Adds it to your message. It isn't sent until you tap Send.")
                    }
                }
                .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity)
    }

    /// "Today", "Yesterday" or the date.
    static func day(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return String(localized: "Today") }
        if calendar.isDateInYesterday(date) { return String(localized: "Yesterday") }
        return date.formatted(.dateTime.day().month(.abbreviated))
    }
}
