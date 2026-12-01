import Foundation
import Testing
@testable import AIDating

struct SafetyTests {
    private func json(_ body: ReportBody) throws -> [String: String] {
        let data = try JSONEncoder().encode(body)
        return try JSONDecoder().decode([String: String].self, from: data)
    }

    @Test func reportBodyLeavesOutMissingFields() throws {
        #expect(try json(ReportBody(reason: "spam_or_scam", details: nil, messageId: nil)) == ["reason": "spam_or_scam"])
    }

    @Test func reportBodyTrimsDetailsAndDropsBlankOnes() throws {
        #expect(try json(ReportBody(reason: "other", details: "  rude  \n", messageId: "m1"))
                == ["reason": "other", "details": "rude", "messageId": "m1"])
        #expect(try json(ReportBody(reason: "other", details: "   ", messageId: nil)) == ["reason": "other"])
    }

    @Test func decodesBlockedList() throws {
        let json = #"{"blocked":[{"blockedAt":"2026-12-01T09:30:00.000Z","person":{"userId":"u1","displayName":"Bo","age":30,"gender":"man","bio":null,"photoUrl":null}}]}"#
        let list = try JSONDecoder().decode(BlockedList.self, from: Data(json.utf8))
        #expect(list.blocked.first?.id == "u1")
        #expect(list.blocked.first?.blockedAt == Date(timeIntervalSince1970: 1_796_117_400))
    }

    @Test func decodesReportReasonsIncludingUnknownKeys() throws {
        let json = #"{"reasons":[{"key":"fake_profile","label":"Fake profile or catfishing"},{"key":"new_reason","label":"New"}]}"#
        let list = try JSONDecoder().decode(ReportReasonList.self, from: Data(json.utf8))
        #expect(list.reasons.map(\.key) == ["fake_profile", "new_reason"])
    }
}

struct SafetyModelTests {
    private static func blocked(_ id: String, daysAgo: Double = 0) -> BlockedPerson {
        BlockedPerson(blockedAt: Date.now.addingTimeInterval(-daysAgo * 86_400), person: .stub(id))
    }

    private func makeModel(_ list: [BlockedPerson] = []) async -> (SafetyModel, MockSafetyService) {
        let service = MockSafetyService()
        await service.setBlocked(list)
        let model = SafetyModel(service: service)
        await model.loadBlocked()
        return (model, service)
    }

    @Test func blockThenHideRemovesThemEverywhereWithAToast() async {
        let (model, service) = await makeModel()
        var removed: [String] = []
        model.onPersonRemoved = { removed.append($0) }
        let tunde = PersonCard.stub("t1", name: "Tunde")
        #expect(await model.block(tunde))
        #expect(await service.blockedIds == ["t1"])
        #expect(removed.isEmpty) // the screen pops first
        model.hide(tunde, toast: "Blocked. You won't see Tunde again.")
        #expect(removed == ["t1"])
        #expect(model.toast == "Blocked. You won't see Tunde again.")
    }

    @Test func blockingSomeoneAlreadyGoneCountsAsDone() async {
        let (model, service) = await makeModel()
        await service.failNext(with: APIError(statusCode: 404, code: .notFound))
        #expect(await model.block(.stub("gone")))
    }

    @Test func failedBlockReportsFailure() async {
        let (model, service) = await makeModel()
        await service.failNext(with: URLError(.notConnectedToInternet))
        #expect(await model.block(.stub("t1")) == false)
    }

    @Test func reportSendsReasonDetailsAndMessage() async throws {
        let (model, service) = await makeModel()
        try await model.report(.stub("t1"), reason: "offensive_messages", details: "rude", messageId: "m1")
        #expect(await service.reports == [.init(userId: "t1", reason: "offensive_messages", details: "rude", messageId: "m1")])
    }

    @Test func failedReportThrowsSoTheSheetKeepsItsInput() async {
        let (model, service) = await makeModel()
        await service.failNext(with: URLError(.timedOut))
        await #expect(throws: URLError.self) {
            try await model.report(.stub("t1"), reason: "spam_or_scam", details: nil, messageId: nil)
        }
    }

    @Test func unblockRemovesTheRowAndUndoPutsItBackInPlaceWithItsDate() async {
        let a = Self.blocked("a"), b = Self.blocked("b", daysAgo: 3), c = Self.blocked("c", daysAgo: 30)
        let (model, service) = await makeModel([a, b, c])
        await model.unblock(b)
        #expect(model.blocked.map(\.id) == ["a", "c"])
        #expect(await service.unblockedIds == ["b"])
        await model.undoUnblock()
        #expect(model.blocked == [a, b, c])
        #expect(await service.blockedIds == ["b"])
        #expect(await service.reports.isEmpty)
    }

    @Test func failedUnblockRestoresTheRow() async {
        let a = Self.blocked("a"), b = Self.blocked("b", daysAgo: 3)
        let (model, service) = await makeModel([a, b])
        await service.failNext(with: URLError(.notConnectedToInternet))
        await model.unblock(a)
        #expect(model.blocked == [a, b])
        #expect(model.lastUnblocked == nil)
        #expect(model.errorMessage != nil)
    }

    @Test func reasonsLoadOnce() async {
        let (model, _) = await makeModel()
        await model.loadReasonsIfNeeded()
        #expect(model.reasons.map(\.key) == ["fake_profile", "other"])
    }

    @Test func blockedDates() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let now = Date(timeIntervalSince1970: 1_796_117_400) // 1 Dec 2026, 09:30 UTC
        func when(_ hoursAgo: Double) -> String {
            BlockedPersonRow.when(now.addingTimeInterval(-hoursAgo * 3600), now: now, calendar: calendar)
        }
        #expect(when(1) == "today")
        #expect(when(10) == "yesterday") // 23:30 the day before
        #expect(when(48) == "2 days ago")
        #expect(when(24 * 28).contains("Nov"))
    }
}

struct RemovePersonTests {
    @Test func discoverDropsThemFromTheDeck() async {
        let service = MockDiscoverService(pages: [[.stub("a"), .stub("b")]])
        let model = DiscoverModel(service: service)
        await model.load()
        model.removePerson("a")
        #expect(model.cards.map(\.userId) == ["b"])
    }

    @Test func savedAndLikesDropThemAndTheirUndo() async {
        let service = MockDiscoverService(pages: [[]])
        await service.setSaved([SavedPerson(savedAt: .now, person: .stub("a")), SavedPerson(savedAt: .now, person: .stub("b"))])
        await service.setLikes([LikedPerson(likedAt: .now, person: .stub("a"))])
        let saved = SavedModel(service: service)
        let likes = LikesModel(service: service)
        await saved.refresh()
        await likes.refresh()
        saved.removePerson("a")
        likes.removePerson("a")
        #expect(saved.saved.map(\.id) == ["b"])
        #expect(likes.likes.isEmpty)
        #expect(likes.total == 0)
    }

    @Test func chatsDropTheirMatchAndConversation() async {
        let store = ChatStore(service: MockChatService(conversations: .make(
            newMatches: [("m1", "Tunde")],
            conversations: [(matchId: "m2", name: "Ada", last: "hi", fromMe: false, unread: 2)]
        )))
        await store.refresh()
        store.removePerson("u-Tunde")
        store.removePerson("u-Ada")
        #expect(store.newMatches.isEmpty)
        #expect(store.conversations.isEmpty)
        #expect(store.totalUnread == 0)
        #expect(store.removedMatchIds == ["m1", "m2"])
    }
}

struct OptimisticBlockTests {
    @Test func blockHidesAtOnceAndSendsBehind() async {
        let service = MockSafetyService()
        let model = SafetyModel(service: service, retryDelays: [.zero, .zero])
        var removed: [String] = [], restored: [String] = []
        model.onPersonRemoved = { removed.append($0) }
        model.onPersonRestored = { restored.append($0) }
        await model.blockAndHide(.stub("t1", name: "Tunde"))
        #expect(removed == ["t1"])
        #expect(restored.isEmpty)
        #expect(await service.blockedIds == ["t1"])
        #expect(model.toast == "Blocked. You won't see Tunde again.")
    }

    @Test func aNetworkFailureIsRetried() async {
        let service = MockSafetyService()
        await service.failNext(with: URLError(.timedOut))
        let model = SafetyModel(service: service, retryDelays: [.zero, .zero])
        var restored: [String] = []
        model.onPersonRestored = { restored.append($0) }
        await model.blockAndHide(.stub("t1"))
        #expect(await service.blockedIds == ["t1"])
        #expect(restored.isEmpty)
    }

    @Test func aBlockThatKeepsFailingBringsThemBack() async {
        let service = MockSafetyService()
        await service.failAlways(with: URLError(.notConnectedToInternet))
        let model = SafetyModel(service: service, retryDelays: [.zero, .zero])
        var restored: [String] = []
        model.onPersonRestored = { restored.append($0) }
        await model.blockAndHide(.stub("t1", name: "Tunde"))
        #expect(restored == ["t1"])
        #expect(model.toast == "Couldn't block Tunde. Check your connection and try again.")
    }

    @Test func discoverPutsARestoredCardBackInPlace() async {
        let model = DiscoverModel(service: MockDiscoverService(pages: [[.stub("a"), .stub("b"), .stub("c")]]))
        await model.load()
        model.removePerson("b")
        model.restorePerson("b")
        #expect(model.cards.map(\.userId) == ["a", "b", "c"])
    }

    @Test func chatsLetARestoredMatchBackIn() async {
        let store = ChatStore(service: MockChatService(conversations: .make(newMatches: [("m1", "Tunde")])))
        await store.refresh()
        store.removePerson("u-Tunde")
        await store.restorePerson("u-Tunde")
        #expect(store.newMatches.map(\.matchId) == ["m1"])
    }
}
