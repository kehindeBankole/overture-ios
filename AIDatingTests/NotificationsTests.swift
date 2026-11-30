import Foundation
import Testing
@testable import AIDating

struct NotificationsTests {
    private static func like(_ id: String, read: Bool = true, minutesAgo: Double = 0) -> AppNotification {
        AppNotification(id: id, createdAt: Date.now.addingTimeInterval(-minutesAgo * 60), read: read, kind: .like)
    }

    private static func match(_ id: String, read: Bool = true) -> AppNotification {
        AppNotification(id: id, createdAt: .now, read: read, kind: .match(matchId: "m-\(id)", person: .stub("p-\(id)")))
    }

    @Test func decodesKnownTypesAndKeepsUnknownOnesHidden() throws {
        let json = #"{"notifications":[{"id":"1","type":"like_received","createdAt":"2026-11-29T10:00:00.000Z","read":false},{"id":"2","type":"new_match","createdAt":"2026-11-29T09:00:00Z","read":true,"matchId":"m1","person":{"userId":"u1","displayName":"Tunde","age":31,"gender":"man","bio":null,"photoUrl":null}},{"id":"3","type":"something_new","createdAt":"2026-11-29T08:00:00Z","read":true}],"unreadCount":1,"nextCursor":null}"#
        let page = try JSONDecoder().decode(NotificationsPage.self, from: Data(json.utf8))
        #expect(page.unreadCount == 1)
        #expect(page.notifications[0].kind == .like)
        #expect(page.notifications[2].kind == .unknown)
        let rows = NotificationRowItem.group(page.notifications, unreadIds: [])
        #expect(rows.count == 2) // the unknown one is skipped
    }

    @Test func consecutiveLikesCollapseAndAnyUnreadMakesTheRowUnread() {
        let list = [Self.like("a", minutesAgo: 1), Self.like("b", minutesAgo: 5), Self.match("c"), Self.like("d")]
        let rows = NotificationRowItem.group(list, unreadIds: ["b"])
        #expect(rows.count == 3)
        guard case .likes(let ids, _, let unread) = rows[0] else {
            Issue.record("Expected a likes row")
            return
        }
        #expect(ids == ["a", "b"])
        #expect(unread)
        #expect(!rows[2].isUnread)
    }

    @Test func aRunOfLikesAcrossTwoPagesMergesIntoOneRow() async {
        let first = NotificationsPage(notifications: [Self.match("m"), Self.like("a")], unreadCount: 0, nextCursor: "1")
        let second = NotificationsPage(notifications: [Self.like("b"), Self.like("c")], unreadCount: 0, nextCursor: nil)
        let model = NotificationsModel(service: MockNotificationsService(pages: [first, second]))
        await model.open()
        await model.loadMore()
        #expect(model.earlierRows.count == 2)
        if case .likes(let ids, _, _) = model.earlierRows[1] {
            #expect(ids == ["a", "b", "c"])
        } else {
            Issue.record("Expected one merged likes row")
        }
    }

    @Test func openingMarksAllReadClearsTheBadgeAndKeepsNewUntilLeaving() async {
        let page = NotificationsPage(notifications: [Self.like("a", read: false), Self.match("b")], unreadCount: 1)
        let service = MockNotificationsService(pages: [page])
        let model = NotificationsModel(service: service)
        await model.refreshBadge()
        #expect(model.unreadCount == 1)
        await model.open()
        #expect(model.unreadCount == 0)
        #expect(await service.markAllReadCount == 1)
        #expect(model.newRows.count == 1)
        #expect(model.newRows.first?.isUnread == true)
        model.close()
        #expect(model.newRows.isEmpty)
    }
}
