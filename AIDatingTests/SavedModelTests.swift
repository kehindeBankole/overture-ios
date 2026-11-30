import Foundation
import Testing
@testable import AIDating

struct SavedModelTests {
    private static func item(_ id: String, daysAgo: Int = 0) -> SavedPerson {
        SavedPerson(savedAt: Date.now.addingTimeInterval(-Double(daysAgo) * 86_400), person: .stub(id))
    }

    /// Waits for background work (bounded, so a bug fails instead of hanging).
    private func eventually(_ condition: () async -> Bool) async {
        for _ in 0..<500 {
            if await condition() { return }
            try? await Task.sleep(for: .milliseconds(2))
        }
    }

    @Test func savingFromDiscoverSendsSaveAndTellsSaved() async {
        let service = MockDiscoverService(pages: [(1...5).map { PersonCard.stub("u\($0)") }])
        let discover = DiscoverModel(service: service)
        var savedPeople: [String] = []
        discover.onSaved = { savedPeople.append($0.userId) }
        await discover.load()
        discover.decide(.save)
        #expect(discover.current?.userId == "u2")
        await eventually { await service.sent.count == 1 }
        #expect(await service.sent == [.init(userId: "u1", decision: .save)])
        #expect(savedPeople == ["u1"])
    }

    @Test func savedFullPutsThePersonBackOnTop() async {
        let service = MockDiscoverService(pages: [(1...5).map { PersonCard.stub("u\($0)") }])
        await service.failNext("u1", with: APIError(statusCode: 409, code: .savedLimitReached))
        let discover = DiscoverModel(service: service)
        var fullAlerts = 0
        discover.onSavedFull = { fullAlerts += 1 }
        await discover.load()
        discover.decide(.save)
        await eventually { fullAlerts == 1 }
        #expect(discover.current?.userId == "u1")
        #expect(fullAlerts == 1)
    }

    @Test func loadsSavedWithLimit() async {
        let service = MockDiscoverService(pages: [[]])
        await service.setSaved([Self.item("a"), Self.item("b", daysAgo: 2)], limit: 2)
        let model = SavedModel(service: service)
        await model.refresh()
        #expect(model.phase == .ready)
        #expect(model.saved.map(\.id) == ["a", "b"])
        #expect(model.isFull)
    }

    @Test func likeFromSavedLeavesTheListAndCanMatch() async {
        let service = MockDiscoverService(pages: [[]], likeResults: ["a": LikeResult(matched: true, matchId: "m1")])
        await service.setSaved([Self.item("a"), Self.item("b")])
        let model = SavedModel(service: service)
        var matches: [String] = []
        model.onMatch = { matches.append($0.matchId) }
        await model.refresh()
        await model.decide(.like, for: Self.item("a"))
        #expect(model.saved.map(\.id) == ["b"])
        #expect(matches == ["m1"])
    }

    @Test func removeThenUndoPutsThemBack() async {
        let service = MockDiscoverService(pages: [[]])
        let a = Self.item("a")
        await service.setSaved([a])
        let model = SavedModel(service: service)
        await model.refresh()
        await model.remove(a)
        #expect(model.saved.isEmpty)
        #expect(model.lastRemoved == a)
        #expect(await service.unsaved == ["a"])
        await model.undoRemove()
        #expect(model.saved.map(\.id) == ["a"])
        #expect(model.lastRemoved == nil)
        #expect(await service.sent.last == .init(userId: "a", decision: .save))
    }

    @Test func failedRemoveRestoresTheTile() async {
        let service = MockDiscoverService(pages: [[]])
        let a = Self.item("a")
        await service.setSaved([a])
        await service.failNext("a", with: URLError(.notConnectedToInternet))
        let model = SavedModel(service: service)
        await model.refresh()
        await model.remove(a)
        #expect(model.saved.map(\.id) == ["a"])
        #expect(model.lastRemoved == nil)
        #expect(model.errorMessage != nil)
    }

    @Test func decodesSavedList() throws {
        let json = #"{"limit":50,"saved":[{"savedAt":"2026-11-29T10:00:00.000Z","person":{"userId":"u1","displayName":"Tunde","age":31,"gender":"man","bio":null,"photoUrl":null}}]}"#
        let list = try JSONDecoder().decode(SavedList.self, from: Data(json.utf8))
        #expect(list.limit == 50)
        #expect(list.saved.first?.person.displayName == "Tunde")
    }
}
