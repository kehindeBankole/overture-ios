import Foundation
import Testing
@testable import AIDating

struct LikesModelTests {
    private static func liked(_ id: String, hoursAgo: Double = 0) -> LikedPerson {
        LikedPerson(likedAt: Date.now.addingTimeInterval(-hoursAgo * 3600), person: .stub(id))
    }

    private func makeModel(_ list: [LikedPerson], likeResults: [String: LikeResult] = [:]) async -> (LikesModel, MockDiscoverService) {
        let service = MockDiscoverService(pages: [[]], likeResults: likeResults)
        await service.setLikes(list)
        let model = LikesModel(service: service)
        await model.refresh()
        return (model, service)
    }

    @Test func loadsPendingLikesNewestFirst() async {
        let (model, _) = await makeModel([Self.liked("a"), Self.liked("b", hoursAgo: 5)])
        #expect(model.phase == .ready)
        #expect(model.likes.map(\.id) == ["a", "b"])
    }

    @Test func unlikeRemovesTheTileAndOffersUndo() async {
        let a = Self.liked("a")
        let (model, service) = await makeModel([a])
        #expect(model.total == 1)
        await model.unlike(a)
        #expect(model.likes.isEmpty)
        #expect(model.total == 0)
        #expect(model.lastUnliked == a)
        #expect(await service.unliked == ["a"])
    }

    @Test func aRefreshThatStartedBeforeTheUnlikeDoesNotBringTheTileBack() async {
        let a = Self.liked("a"), b = Self.liked("b", hoursAgo: 1)
        let (model, service) = await makeModel([a, b])
        await service.holdNextLikesFetch()
        let refresh = Task { await model.refresh() }
        for _ in 0..<500 where !(await service.isHoldingLikesFetch) {
            try? await Task.sleep(for: .milliseconds(2))
        }
        await model.unlike(a)
        await service.releaseLikesFetch()
        await refresh.value
        #expect(model.likes.map(\.id) == ["b"])
        #expect(model.total == 1)

        await model.refresh()
        #expect(model.likes.map(\.id) == ["b"])
    }

    @Test func undoLikesThemAgainAndCanMatch() async {
        let a = Self.liked("a")
        let (model, service) = await makeModel([a], likeResults: ["a": LikeResult(matched: true, matchId: "m1")])
        var matched: [String] = []
        model.onMatch = { matched.append($0.matchId) }
        await model.unlike(a)
        await model.undoUnlike()
        #expect(await service.sent.last == .init(userId: "a", decision: .like))
        #expect(matched == ["m1"])
        #expect(model.likes.isEmpty) // a match now, so not a pending like
    }

    @Test func undoWithoutAMatchPutsTheTileBack() async {
        let a = Self.liked("a")
        let (model, _) = await makeModel([a])
        await model.unlike(a)
        await model.undoUnlike()
        #expect(model.likes.map(\.id) == ["a"])
        #expect(model.lastUnliked == nil)
    }

    @Test func alreadyMatchedShowsTheAlertAndRefreshesMatches() async {
        let a = Self.liked("a")
        let (model, service) = await makeModel([a])
        await service.failNext("a", with: APIError(statusCode: 409, code: .alreadyMatched))
        var refreshed = 0
        model.onMatchesChanged = { refreshed += 1 }
        await model.unlike(a)
        #expect(model.alreadyMatched?.userId == "a")
        #expect(model.lastUnliked == nil)
        #expect(model.likes.isEmpty)
        #expect(refreshed == 1)
    }

    @Test func networkFailureRestoresTheTile() async {
        let a = Self.liked("a")
        let (model, service) = await makeModel([a])
        await service.failNext("a", with: URLError(.notConnectedToInternet))
        await model.unlike(a)
        #expect(model.likes.map(\.id) == ["a"])
        #expect(model.errorMessage != nil)
    }

    @Test func decodesLikes() throws {
        let json = #"{"total":1,"nextCursor":"c1","likes":[{"likedAt":"2026-11-29T10:07:00.000Z","person":{"userId":"u1","displayName":"Bo","age":30,"gender":"man","bio":null,"photoUrl":null}}]}"#
        let page = try JSONDecoder().decode(LikesPage.self, from: Data(json.utf8))
        #expect(page.likes.first?.person.displayName == "Bo")
        #expect(page.total == 1)
        #expect(page.nextCursor == "c1")
    }
}
