import Foundation
@testable import AIDating

actor MockNotificationsService: NotificationsService {
    private var pages: [NotificationsPage]
    private(set) var markAllReadCount = 0

    init(pages: [NotificationsPage]) {
        self.pages = pages
    }

    func fetch(before cursor: String?) async throws -> NotificationsPage {
        let index = cursor.flatMap(Int.init) ?? 0
        return pages[min(index, pages.count - 1)]
    }

    func markAllRead() async throws {
        markAllReadCount += 1
    }
}
