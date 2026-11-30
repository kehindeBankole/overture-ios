import Foundation
import Testing
@testable import AIDating

struct DiscoverModelTests {
    private static func cards(_ ids: ClosedRange<Int>) -> [PersonCard] {
        ids.map { PersonCard.stub("u\($0)") }
    }

    /// Waits for background work started by `decide` (bounded, so a bug fails instead of hanging).
    private func eventually(_ condition: () async -> Bool) async {
        for _ in 0..<500 {
            if await condition() { return }
            try? await Task.sleep(for: .milliseconds(2))
        }
    }

    @Test func loadShowsTheFeed() async {
        let model = DiscoverModel(service: MockDiscoverService(pages: [Self.cards(1...10)]))
        await model.load()
        #expect(model.phase == .ready)
        #expect(model.current?.userId == "u1")
        #expect(model.upNext?.userId == "u2")
    }

    @Test func emptyFeedIsReadyWithNoCards() async {
        let model = DiscoverModel(service: MockDiscoverService(pages: [[]]))
        await model.load()
        #expect(model.phase == .ready)
        #expect(model.cards.isEmpty)
    }

    @Test func networkFailureOnFirstLoadShowsRetry() async {
        let service = MockDiscoverService(pages: [Self.cards(1...3)])
        await service.failNextFetch(with: URLError(.notConnectedToInternet))
        let model = DiscoverModel(service: service)
        await model.load()
        #expect(model.phase == .failed)
        await model.load()
        #expect(model.phase == .ready)
    }

    @Test func decisionIsOptimisticAndSent() async {
        let service = MockDiscoverService(pages: [Self.cards(1...10)])
        let model = DiscoverModel(service: service)
        await model.load()
        model.decide(.like)
        // The card leaves at once, before the request finishes.
        #expect(model.current?.userId == "u2")
        model.decide(.pass)
        await eventually { await service.sent.count == 2 }
        #expect(await service.sent == [.init(userId: "u1", decision: .like), .init(userId: "u2", decision: .pass)])
    }

    @Test func mutualLikeOpensTheMatch() async {
        let service = MockDiscoverService(pages: [Self.cards(1...10)], likeResults: ["u1": LikeResult(matched: true, matchId: "m1")])
        let model = DiscoverModel(service: service)
        await model.load()
        model.decide(.like)
        await eventually { model.match != nil }
        #expect(model.match == DiscoverMatch(matchId: "m1", person: .stub("u1")))
    }

    @Test func unavailablePersonIsDroppedSilently() async {
        let service = MockDiscoverService(pages: [Self.cards(1...10)])
        await service.failNext("u1", with: APIError(statusCode: 404, code: .notFound))
        let model = DiscoverModel(service: service, retryDelay: { _ in .zero })
        await model.load()
        model.decide(.like)
        try? await Task.sleep(for: .milliseconds(50))
        #expect(model.retryQueue.isEmpty)
        #expect(model.match == nil)
        #expect(await service.sent.isEmpty)
        #expect(model.current?.userId == "u2")
    }

    @Test func networkFailureIsRetriedAndTheCardNeverComesBack() async {
        let service = MockDiscoverService(pages: [Self.cards(1...10)])
        await service.failNext("u1", with: URLError(.timedOut), URLError(.networkConnectionLost))
        let model = DiscoverModel(service: service, retryDelay: { _ in .milliseconds(1) })
        await model.load()
        model.decide(.like)
        #expect(model.current?.userId == "u2")
        await eventually { await service.sent.count == 1 }
        #expect(await service.sent == [.init(userId: "u1", decision: .like)])
        await eventually { model.retryQueue.isEmpty }
        #expect(model.retryQueue.isEmpty)
        #expect(!model.cards.contains { $0.userId == "u1" })
    }

    @Test func refillsWhenThreeAreLeftWithoutDuplicates() async {
        // Page 2 still contains u1 (decision not landed yet) and u4 (already in the deck).
        let page2 = [PersonCard.stub("u1"), .stub("u4"), .stub("u5"), .stub("u6")]
        let service = MockDiscoverService(pages: [Self.cards(1...4), page2])
        let model = DiscoverModel(service: service)
        await model.load()
        model.decide(.pass) // 3 left → fetch the next page
        await eventually { model.cards.count == 5 }
        #expect(model.cards.map(\.userId) == ["u2", "u3", "u4", "u5", "u6"])
    }

    @Test func onboardingIncompleteHandsBackToOnboarding() async {
        let service = MockDiscoverService(pages: [[]])
        await service.failNextFetch(with: APIError(statusCode: 403, code: .onboardingIncomplete))
        var handedBack = false
        let model = DiscoverModel(service: service, onOnboardingIncomplete: { handedBack = true })
        await model.load()
        #expect(handedBack)
    }

    @Test func expiredSessionReturnsToWelcome() async {
        let service = MockDiscoverService(pages: [[]])
        await service.failNextFetch(with: APIError(statusCode: 401, code: .unauthorized))
        var expired = false
        let model = DiscoverModel(service: service, onSessionExpired: { expired = true })
        await model.load()
        #expect(expired)
    }

    @Test(arguments: [
        (URLError(.timedOut) as any Error, true),
        (APIError(statusCode: 500, code: .internalError), true),
        (APIError(statusCode: 404, code: .notFound), false),
        (APIError(statusCode: 400, code: .validationFailed), false),
    ])
    func retryableErrors(error: any Error, retryable: Bool) {
        #expect(DiscoverModel.isRetryable(error) == retryable)
    }

    @Test func decodesFeedWithHiddenGenderAndNoPhoto() throws {
        let json = #"{"cards":[{"userId":"6f1c","displayName":"Ada Obi","age":28,"gender":null,"bio":null,"photoUrl":null},{"userId":"7a2d","displayName":"Bo","age":31,"gender":"non_binary","bio":"Hi","photoUrl":null}]}"#
        let feed = try JSONDecoder().decode(DiscoverFeed.self, from: Data(json.utf8))
        #expect(feed.cards[0].gender == nil)
        #expect(feed.cards[0].initials == "AO")
        #expect(feed.cards[1].gender == .nonBinary)
        #expect(feed.cards[1].photoUrl == nil)
    }

    @Test func decodesLikeResults() throws {
        let matched = try JSONDecoder().decode(LikeResult.self, from: Data(#"{"matched":true,"matchId":"m1"}"#.utf8))
        let notMatched = try JSONDecoder().decode(LikeResult.self, from: Data(#"{"matched":false}"#.utf8))
        #expect(matched == LikeResult(matched: true, matchId: "m1"))
        #expect(notMatched == LikeResult(matched: false))
    }

    @Test func emptyFeedReportsPeopleWhoCanComeBack() async {
        let service = MockDiscoverService(pages: [[]])
        await service.setPassed(4)
        let model = DiscoverModel(service: service)
        await model.load()
        #expect(model.cards.isEmpty)
        #expect(model.passedCount == 4)
    }

    @Test func lookAgainShowsThePassedPeopleStraightFromTheResponse() async {
        let service = MockDiscoverService(pages: [Self.cards(1...1)])
        let model = DiscoverModel(service: service)
        await model.load()
        model.decide(.pass) // u1 passed this session
        await service.setPassed(1, resetPage: [.stub("u1"), .stub("u9")])
        #expect(await model.lookAgain())
        #expect(model.cards.map(\.userId) == ["u1", "u9"])
        #expect(model.passedCount == 0)
        #expect(model.resetError == nil)
    }

    @Test func lookAgainFailureShowsTheFootnote() async {
        let service = MockDiscoverService(pages: [[]])
        await service.setPassed(2, resetError: URLError(.timedOut))
        let model = DiscoverModel(service: service)
        await model.load()
        #expect(!(await model.lookAgain()))
        #expect(model.resetError == "Couldn't load people. Try again.")
        #expect(model.cards.isEmpty)
    }

    @Test func passingCountsAtOnceSoTheEmptyStateCanOfferLookAgain() async {
        let service = MockDiscoverService(pages: [Self.cards(1...2)])
        let model = DiscoverModel(service: service)
        await model.load()
        #expect(model.passedCount == 0)
        model.decide(.pass)
        model.decide(.pass)
        #expect(model.cards.isEmpty)
        #expect(model.passedCount == 2)
    }
}
