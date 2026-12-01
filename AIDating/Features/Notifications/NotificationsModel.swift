import Foundation
import Observation

/// The notifications list and the bell badge.
@Observable
final class NotificationsModel {
    enum Phase: Equatable {
        case loading, ready, failed
    }

    private(set) var phase: Phase = .loading
    private(set) var notifications: [AppNotification] = []
    /// The bell badge.
    private(set) var unreadCount = 0
    /// Unread when the list opened: they stay in "New", with the unread look, until you leave.
    private(set) var unreadAtOpen: Set<String> = []
    private var nextCursor: String?
    private var isLoadingMore = false

    var hasMore: Bool { nextCursor != nil }
    var newRows: [NotificationRowItem] {
        NotificationRowItem.group(notifications.filter { unreadAtOpen.contains($0.id) }, unreadIds: unreadAtOpen)
    }
    var earlierRows: [NotificationRowItem] {
        NotificationRowItem.group(notifications.filter { !unreadAtOpen.contains($0.id) }, unreadIds: unreadAtOpen)
    }
    var isEmpty: Bool { newRows.isEmpty && earlierRows.isEmpty }

    private let service: any NotificationsService
    private let onSessionExpired: () -> Void

    init(service: any NotificationsService, onSessionExpired: @escaping () -> Void = {}) {
        self.service = service
        self.onSessionExpired = onSessionExpired
    }

    /// The badge only (Home appears, app foregrounds).
    func refreshBadge() async {
        if let page = try? await service.fetch(before: nil) {
            unreadCount = page.unreadCount
        }
    }

    /// The list opens: load, remember what was unread, then mark all read and clear the badge.
    func open() async {
        if phase == .failed { phase = .loading }
        do {
            let page = try await service.fetch(before: nil)
            notifications = page.notifications
            nextCursor = page.nextCursor
            unreadAtOpen = Set(page.notifications.filter { !$0.read }.map(\.id))
            phase = .ready
            if page.unreadCount > 0 {
                try? await service.markAllRead()
            }
            unreadCount = 0
        } catch {
            if let error = error as? APIError, error.code == .unauthorized {
                onSessionExpired()
                return
            }
            if phase != .ready { phase = .failed }
        }
    }

    /// `notification.new` / `notifications.changed` over the WebSocket.
    func handle(_ event: RealtimeEvent) {
        switch event {
        case .notificationNew(let notification, let unread):
            unreadCount = unread
            guard !notifications.contains(where: { $0.id == notification.id }) else { return }
            notifications.insert(notification, at: 0)
            if phase == .ready {
                // On screen: it slides into New.
                unreadAtOpen.insert(notification.id)
            }
        case .notificationsChanged(let unread):
            unreadCount = unread
        default:
            break
        }
    }

    /// Leaving the list: rows drop their unread look next time.
    func close() {
        unreadAtOpen = []
    }

    /// Blocked or reported: their match notifications go. Likes never say who, so they stay.
    func removePerson(_ userId: String) {
        notifications.removeAll {
            if case .match(_, let person) = $0.kind { return person.userId == userId }
            return false
        }
    }

    func loadMore() async {
        guard let cursor = nextCursor, !isLoadingMore else { return }
        isLoadingMore = true
        defer { isLoadingMore = false }
        guard let page = try? await service.fetch(before: cursor) else { return }
        let known = Set(notifications.map(\.id))
        notifications.append(contentsOf: page.notifications.filter { !known.contains($0.id) })
        nextCursor = page.nextCursor
    }
}
