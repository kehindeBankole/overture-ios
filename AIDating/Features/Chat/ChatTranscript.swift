import Foundation

/// Transcript groups and timestamps: the same sender within 60 s is one group (tail on the
/// last bubble only); a time header at the top and after any gap over 1 h.
nonisolated enum ChatTranscript {
    static let groupWindow: TimeInterval = 60
    static let timestampGap: TimeInterval = 60 * 60

    static func rows(_ messages: [ChatMessage]) -> [ChatRow] {
        let myLastIndex = messages.lastIndex(where: \.fromMe)
        var starts: [Bool] = []
        var stamps: [Date?] = []
        for (index, message) in messages.enumerated() {
            guard index > 0 else {
                starts.append(true)
                stamps.append(message.sentAt)
                continue
            }
            let previous = messages[index - 1]
            let gap = message.sentAt.timeIntervalSince(previous.sentAt)
            let stamp = gap > timestampGap ? message.sentAt : nil
            stamps.append(stamp)
            starts.append(stamp != nil || previous.fromMe != message.fromMe || gap > groupWindow)
        }
        return messages.indices.map { index in
            let isLast = index == messages.count - 1
            return ChatRow(
                message: messages[index],
                timestamp: stamps[index],
                isGroupStart: starts[index],
                hasTail: isLast || starts[index + 1],
                isMyLast: index == myLastIndex
            )
        }
    }

    /// "Today 6:40 PM", "Yesterday 6:40 PM", "Mon 6:40 PM", "28 Nov 6:40 PM".
    static func header(_ date: Date, now: Date = .now, calendar: Calendar = .current) -> String {
        let time = date.formatted(date: .omitted, time: .shortened)
        if calendar.isDate(date, inSameDayAs: now) { return String(localized: "Today \(time)") }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(date, inSameDayAs: yesterday) {
            return String(localized: "Yesterday \(time)")
        }
        if let days = calendar.dateComponents([.day], from: date, to: now).day, days < 7 {
            return "\(date.formatted(.dateTime.weekday(.abbreviated))) \(time)"
        }
        return "\(date.formatted(.dateTime.day().month(.abbreviated))) \(time)"
    }
}
