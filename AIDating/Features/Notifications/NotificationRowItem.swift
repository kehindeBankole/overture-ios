import Foundation

/// What a notification row shows: one match, or one or more consecutive likes collapsed into
/// "{n} people like you" (newest time; unread if any is unread).
nonisolated enum NotificationRowItem: Identifiable, Hashable, Sendable {
    case likes(ids: [String], newest: Date, isUnread: Bool)
    case match(id: String, matchId: String, person: PersonCard, createdAt: Date, isUnread: Bool)

    var id: String {
        switch self {
        case .likes(let ids, _, _): "likes-\(ids.first ?? "")"
        case .match(let id, _, _, _, _): id
        }
    }

    var isUnread: Bool {
        switch self {
        case .likes(_, _, let unread), .match(_, _, _, _, let unread): unread
        }
    }

    /// Collapses runs of consecutive likes. Works on everything loaded so far, so a run that
    /// spans two pages merges into one row. Unknown kinds are skipped.
    /// `unreadIds`: what counts as unread (the snapshot taken when the list opened).
    static func group(_ notifications: [AppNotification], unreadIds: Set<String>) -> [NotificationRowItem] {
        var rows: [NotificationRowItem] = []
        for notification in notifications {
            let unread = unreadIds.contains(notification.id)
            switch notification.kind {
            case .like:
                if case .likes(let ids, let newest, let wasUnread)? = rows.last {
                    rows[rows.count - 1] = .likes(ids: ids + [notification.id], newest: newest, isUnread: wasUnread || unread)
                } else {
                    rows.append(.likes(ids: [notification.id], newest: notification.createdAt, isUnread: unread))
                }
            case .match(let matchId, let person):
                rows.append(.match(id: notification.id, matchId: matchId, person: person, createdAt: notification.createdAt, isUnread: unread))
            case .unknown:
                continue
            }
        }
        return rows
    }
}
