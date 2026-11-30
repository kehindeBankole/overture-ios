import SwiftUI

/// Messages row (80 pt): 56 pt avatar, name (Headline), "Your turn" chip when their last
/// message is read, time on the right. Unread: semibold labelPrimary preview, accent time and
/// a 10 pt accent dot. Read: labelSecondary preview. Own last message: "You: …".
struct MessageRow: View {
    let person: PersonCard
    let lastMessage: ChatMessage
    let isUnread: Bool
    let isYourTurn: Bool

    var body: some View {
        HStack(spacing: 12) {
            ProfilePhoto(url: person.photoUrl, initials: person.initials, cornerRadius: 28)
                .frame(width: 56, height: 56)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(person.displayName)
                        .font(.headline)
                        .foregroundStyle(Palette.labelPrimary)
                    if isYourTurn {
                        Text("Your turn")
                            .font(.footnote)
                            .foregroundStyle(Palette.labelPrimary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Palette.fillSecondary, in: .capsule)
                    }
                    Spacer(minLength: 4)
                    Text(Self.time(lastMessage.sentAt))
                        .font(.footnote)
                        .foregroundStyle(isUnread ? Palette.accent : Palette.labelSecondary)
                }
                HStack(spacing: 8) {
                    Text(lastMessage.fromMe ? "You: \(lastMessage.text)" : lastMessage.text)
                        .font(isUnread ? .subheadline.weight(.semibold) : .subheadline)
                        .foregroundStyle(isUnread ? Palette.labelPrimary : Palette.labelSecondary)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if isUnread {
                        Circle().fill(Palette.accent).frame(width: 10, height: 10)
                    }
                }
            }
        }
        .padding(.horizontal, Metrics.space16)
        .frame(minHeight: 80)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityValue(isUnread ? "Unread" : "")
    }

    /// "2m", "Yesterday", "Mon", or a date.
    static func time(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            let minutes = Int(Date.now.timeIntervalSince(date) / 60)
            if minutes < 60 { return minutes < 1 ? String(localized: "now") : "\(minutes)m" }
            return date.formatted(date: .omitted, time: .shortened)
        }
        if calendar.isDateInYesterday(date) { return String(localized: "Yesterday") }
        if let days = calendar.dateComponents([.day], from: date, to: .now).day, days < 7 {
            return date.formatted(.dateTime.weekday(.abbreviated))
        }
        return date.formatted(.dateTime.day().month(.abbreviated))
    }
}
