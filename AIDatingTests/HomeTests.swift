import Foundation
import Testing
@testable import AIDating

struct HomeTests {
    static let fullJSON = #"{"displayName":"Ada","mode":"agent","likesYouCount":5,"newMatches":[{"matchId":"m1","matchedAt":"2026-11-29T10:00:00.000Z","person":{"userId":"u1","displayName":"Dayo","age":30,"gender":"man","bio":null,"photoUrl":null}}],"unreadConversations":{"count":4,"latest":[]},"savedCount":2,"profileGaps":["prompts","future_gap","basics"],"unreadNotifications":1}"#

    static func decode(_ json: String) throws -> HomeData {
        try JSONDecoder().decode(HomeData.self, from: Data(json.utf8))
    }

    @Test func decodesAndDropsUnknownGaps() throws {
        let data = try Self.decode(Self.fullJSON)
        #expect(data.displayName == "Ada")
        #expect(data.mode == .agent)
        #expect(data.likesYouCount == 5)
        #expect(data.newMatches.first?.person.displayName == "Dayo")
        #expect(data.unreadConversations.count == 4)
        #expect(data.profileGaps == [.prompts, .basics])
        #expect(!data.isNewUser)
    }

    @Test func missingFieldsMeanANewUser() throws {
        let data = try Self.decode(#"{"displayName":"Ada"}"#)
        #expect(data.isNewUser)
        #expect(data.savedCount == 0)
        #expect(data.mode == nil)
    }

    @Test func greetingFollowsLocalHour() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        func at(_ hour: Int) -> Date {
            calendar.date(from: DateComponents(year: 2026, month: 11, day: 29, hour: hour))!
        }
        #expect(HomeModel.greeting(at: at(5), calendar: calendar) == .morning)
        #expect(HomeModel.greeting(at: at(11), calendar: calendar) == .morning)
        #expect(HomeModel.greeting(at: at(12), calendar: calendar) == .afternoon)
        #expect(HomeModel.greeting(at: at(17), calendar: calendar) == .evening)
        #expect(HomeModel.greeting(at: at(3), calendar: calendar) == .evening)
    }

    @Test func refreshIfStaleSkipsAFreshLoad() async throws {
        let service = MockHomeService(.success(try Self.decode(Self.fullJSON)))
        let model = HomeModel(service: service)
        await model.refreshIfStale()
        await model.refreshIfStale()
        #expect(await service.fetchCount == 1)
        #expect(model.phase == .ready)
    }

    @Test func aFailedRefreshKeepsShownData() async throws {
        let service = MockHomeService(.success(try Self.decode(Self.fullJSON)))
        let model = HomeModel(service: service)
        await model.refresh()
        await service.set(.failure(URLError(.notConnectedToInternet)))
        await model.refresh()
        #expect(model.phase == .ready)
        #expect(model.data?.displayName == "Ada")
    }

    @Test func firstLoadFailureShowsError() async {
        let model = HomeModel(service: MockHomeService(.failure(URLError(.timedOut))))
        await model.refresh()
        #expect(model.phase == .failed)
    }

    @Test func onboardingIncompleteHandsBack() async {
        var handedBack = false
        let model = HomeModel(
            service: MockHomeService(.failure(APIError(statusCode: 403, code: .onboardingIncomplete))),
            onOnboardingIncomplete: { handedBack = true }
        )
        await model.refresh()
        #expect(handedBack)
    }
}
