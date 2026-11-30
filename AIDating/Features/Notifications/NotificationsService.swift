/// In-app notifications. Live: `LiveNotificationsService`. Test double: `MockNotificationsService`.
nonisolated protocol NotificationsService: Sendable {
    /// Newest first, 30 per page. Items vanish server-side when no longer true: refetch.
    func fetch(before cursor: String?) async throws -> NotificationsPage
    /// Marks everything read (when the list opens).
    func markAllRead() async throws
}

nonisolated struct LiveNotificationsService: NotificationsService {
    let client: APIClient

    func fetch(before cursor: String?) async throws -> NotificationsPage {
        var path = "notifications?limit=30"
        if let cursor, let encoded = cursor.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
            path += "&before=\(encoded)"
        }
        return try await client.get(path)
    }

    func markAllRead() async throws {
        let _: EmptyResponse = try await client.post("notifications/read")
    }
}
