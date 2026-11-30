import Foundation
import Testing
@testable import AIDating

struct ChatStoreTests {
    private func eventually(_ condition: () async -> Bool) async {
        for _ in 0..<500 {
            if await condition() { return }
            try? await Task.sleep(for: .milliseconds(2))
        }
    }

    private func makeStore(_ response: ConversationsResponse) async -> (ChatStore, MockChatService) {
        let service = MockChatService(conversations: response)
        let store = ChatStore(service: service)
        await store.refresh()
        return (store, service)
    }

    @Test func listsSplitNewMatchesAndConversations() async {
        let (store, _) = await makeStore(.make(newMatches: [("m1", "Tunde")], conversations: [("m2", "Emeka", "Hey", false, 2)]))
        #expect(store.newMatches.map(\.matchId) == ["m1"])
        #expect(store.conversations.map(\.matchId) == ["m2"])
        #expect(store.totalUnread == 2)
        #expect(store.isUnread("m2"))
    }

    @Test func firstMessageMovesTheMatchToMessagesAndConfirmsByClientId() async {
        let (store, service) = await makeStore(.make(newMatches: [("m1", "Tunde")]))
        let match = store.newMatches[0]
        store.send("  Hey Tunde  ", in: match)
        #expect(store.newMatches.isEmpty)
        #expect(store.conversations.first?.matchId == "m1")
        #expect(store.messages(for: "m1").first?.status == .sending)
        await eventually { store.messages(for: "m1").first?.status == .sent }
        #expect(store.messages(for: "m1").map(\.text) == ["Hey Tunde"])
        #expect(await service.sentIds.count == 1)
    }

    @Test func failedSendRetriesWithTheSameClientMessageId() async {
        let (store, service) = await makeStore(.make(newMatches: [("m1", "Tunde")]))
        await service.failNextSend(with: URLError(.notConnectedToInternet))
        store.send("Hi", in: store.newMatches[0])
        await eventually { store.messages(for: "m1").first?.status == .failed }
        let failed = store.messages(for: "m1")[0]
        store.retry(failed, in: "m1")
        await eventually { store.messages(for: "m1").first?.status == .sent }
        #expect(await service.sentIds == [failed.clientMessageId!])
        #expect(store.messages(for: "m1").count == 1)
    }

    @Test func incomingMessageCountsAsUnreadWhenTheChatIsClosed() async {
        let (store, _) = await makeStore(.make(conversations: [("m2", "Emeka", "Hey", true, 0)]))
        store.handle(.messageNew(matchId: "m2", message: ServerMessage(id: "n1", text: "Hi back", fromMe: false, sentAt: .now, clientMessageId: nil)))
        #expect(store.conversations.first?.unreadCount == 1)
        #expect(store.totalUnread == 1)
        #expect(store.lastMessage("m2")?.text == "Hi back")
        #expect(!store.isYourTurn("m2")) // unread, so not "Your turn" yet
    }

    @Test func incomingMessageInTheOpenChatIsMarkedRead() async {
        let (store, service) = await makeStore(.make(conversations: [("m2", "Emeka", "Hey", true, 0)]))
        await store.open("m2")
        store.handle(.messageNew(matchId: "m2", message: ServerMessage(id: "n1", text: "Hi back", fromMe: false, sentAt: .now, clientMessageId: nil)))
        await eventually { await service.readMatchIds.count >= 2 }
        #expect(store.conversations.first?.unreadCount == 0)
        #expect(store.messages(for: "m2").last?.text == "Hi back")
    }

    @Test func myOwnEchoDoesNotDuplicateTheBubble() async {
        let (store, _) = await makeStore(.make(newMatches: [("m1", "Tunde")]))
        store.send("Hi", in: store.newMatches[0])
        let mine = store.messages(for: "m1")[0]
        store.handle(.messageNew(matchId: "m1", message: ServerMessage(id: "s9", text: "Hi", fromMe: true, sentAt: .now, clientMessageId: mine.clientMessageId)))
        #expect(store.messages(for: "m1").count == 1)
    }

    @Test func unmatchRemovesTheChatEverywhere() async {
        let (store, service) = await makeStore(.make(conversations: [("m2", "Emeka", "Hey", false, 1)]))
        #expect(await store.unmatch("m2"))
        #expect(store.conversations.isEmpty)
        #expect(store.totalUnread == 0)
        #expect(store.removedMatchIds.contains("m2"))
        #expect(await service.unmatched == ["m2"])
    }

    @Test func matchRemovedEventClosesTheChat() async {
        let (store, _) = await makeStore(.make(newMatches: [("m1", "Tunde")]))
        store.handle(.matchRemoved(matchId: "m1"))
        #expect(store.newMatches.isEmpty)
        #expect(store.removedMatchIds.contains("m1"))
    }

    @Test func decodesRealtimeEvents() {
        let message = #"{"event":"message.new","data":{"matchId":"m1","message":{"id":"1","text":"Hey","fromMe":false,"sentAt":"2026-11-29T10:00:00.000Z","clientMessageId":null}}}"#
        guard case .messageNew(let matchId, let decoded)? = RealtimeEvent.decode(Data(message.utf8)) else {
            Issue.record("message.new didn't decode")
            return
        }
        #expect(matchId == "m1")
        #expect(decoded.text == "Hey")
        guard case .unreadChanged(let total)? = RealtimeEvent.decode(Data(#"{"event":"unread.changed","data":{"totalUnread":3}}"#.utf8)) else {
            Issue.record("unread.changed didn't decode")
            return
        }
        #expect(total == 3)
        #expect(RealtimeEvent.decode(Data(#"{"event":"something.else","data":{}}"#.utf8)) == nil)
    }

    @Test func startersComeFromThePromptInterestAndABasic() throws {
        var details = ProfileDetails()
        details.prompts = [PromptAnswer(promptId: "perfect_sunday", answer: "Church, then suya.")]
        details.interests = ["afrobeats"]
        details.area = "Lekki, Lagos"
        let person = PersonCard(userId: "u1", displayName: "Tunde", age: 31, gender: .man, bio: nil, photoUrl: nil, details: details)
        let json = #"{"relationshipGoals":[],"religions":[],"drinking":[],"smoking":[],"hasChildren":[],"familyPlans":[],"languages":[],"interests":[{"key":"afrobeats","label":"Afrobeats"}],"prompts":[],"limits":{"heightMinCm":120,"heightMaxCm":230,"textMax":60,"languagesMax":5,"interestsMax":10,"promptsMax":3,"promptAnswerMax":200}}"#
        let options = try JSONDecoder().decode(ProfileOptions.self, from: Data(json.utf8))
        let starters = ChatStarters.make(for: person, options: options)
        #expect(starters.count == 3)
        #expect(starters[1] == "Afrobeats! What got you into it?")
    }
}
