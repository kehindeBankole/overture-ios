import Foundation
import Testing
@testable import AIDating

/// Chat v2: tapbacks, replies and typing.
struct ChatV2Tests {
    private func eventually(_ condition: () async -> Bool) async {
        for _ in 0..<500 {
            if await condition() { return }
            try? await Task.sleep(for: .milliseconds(2))
        }
    }

    private func storeWithIncoming() async -> (ChatStore, MockChatService) {
        let service = MockChatService(conversations: .make(conversations: [("m2", "Emeka", "Hey", false, 0)]))
        let store = ChatStore(service: service)
        await store.refresh()
        store.handle(.messageNew(matchId: "m2", message: ServerMessage(id: "n1", text: "Free Saturday?", fromMe: false, sentAt: .now, clientMessageId: nil)))
        return (store, service)
    }

    @Test func tappingTheSameTapbackRemovesItAndAnotherReplacesIt() {
        let theirs = MessageReaction(reaction: .haha, fromMe: false)
        let added = MessageReaction.toggling(.heart, in: [theirs])
        #expect(added == [theirs, MessageReaction(reaction: .heart, fromMe: true)])
        #expect(MessageReaction.toggling(.heart, in: added) == [theirs])
        #expect(MessageReaction.toggling(.question, in: added).last?.reaction == .question)
    }

    @Test func reactShowsAtOnceAndRevertsOnFailure() async {
        let (store, service) = await storeWithIncoming()
        let message = store.messages(for: "m2")[0]
        await store.react(.heart, to: message, in: "m2")
        #expect(store.messages(for: "m2")[0].reactions == [MessageReaction(reaction: .heart, fromMe: true)])

        await service.failNextReaction(with: URLError(.timedOut))
        await store.react(.thumbsUp, to: store.messages(for: "m2")[0], in: "m2")
        #expect(store.messages(for: "m2")[0].reactions == [MessageReaction(reaction: .heart, fromMe: true)])
    }

    @Test func liveReactionEventUpdatesTheMessage() async {
        let (store, _) = await storeWithIncoming()
        store.handle(.messageReaction(matchId: "m2", messageId: "n1", reactions: [MessageReaction(reaction: .question, fromMe: false)]))
        #expect(store.messages(for: "m2")[0].reactions.first?.reaction == .question)
    }

    @Test func replySendsTheOriginalsServerId() async {
        let (store, service) = await storeWithIncoming()
        let original = store.messages(for: "m2")[0]
        let match = store.conversations[0].match
        store.send("Yes!", in: match, replyingTo: original)
        #expect(store.messages(for: "m2").last?.replyTo?.messageId == "n1")
        await eventually { store.messages(for: "m2").last?.status == .sent }
        #expect(await service.replyIds == ["n1"])
    }

    @Test func typingShowsUntilTheirMessageArrives() async {
        let (store, _) = await storeWithIncoming()
        store.handle(.typing(matchId: "m2", isTyping: true))
        #expect(store.isTyping("m2"))
        store.handle(.messageNew(matchId: "m2", message: ServerMessage(id: "n2", text: "Ok", fromMe: false, sentAt: .now, clientMessageId: nil)))
        #expect(!store.isTyping("m2"))
    }

    @Test func myTypingSendsTrueOnceThenFalseWhenCleared() async {
        let (store, _) = await storeWithIncoming()
        var sent: [Bool] = []
        store.onTypingChanged = { _, isTyping in sent.append(isTyping) }
        store.draftChanged("H", in: "m2")
        store.draftChanged("Hi", in: "m2")
        store.draftChanged("", in: "m2")
        #expect(sent == [true, false])
    }

    @Test func decodesReactionAndTypingEventsAndSkipsUnknownReactions() throws {
        let reaction = #"{"event":"message.reaction","data":{"matchId":"m","messageId":"x","reactions":[{"reaction":"thumbs_up","fromMe":true},{"reaction":"sparkle","fromMe":false}]}}"#
        guard case .messageReaction(_, let id, let reactions) = RealtimeEvent.decode(Data(reaction.utf8)) else {
            Issue.record("Expected message.reaction")
            return
        }
        #expect(id == "x")
        #expect(reactions == [MessageReaction(reaction: .thumbsUp, fromMe: true)])

        let typing = #"{"event":"typing","data":{"matchId":"m","isTyping":true}}"#
        guard case .typing(let matchId, let isTyping) = RealtimeEvent.decode(Data(typing.utf8)) else {
            Issue.record("Expected typing")
            return
        }
        #expect(matchId == "m" && isTyping)
    }

    @Test func messageDecodesReplyAndReactions() throws {
        let json = #"{"id":"a","text":"Yes","fromMe":true,"sentAt":"2026-11-30T10:00:00Z","clientMessageId":null,"replyTo":{"messageId":"b","fromMe":false,"text":"Free?"},"reactions":[{"reaction":"heart","fromMe":false}]}"#
        let message = try JSONDecoder().decode(ServerMessage.self, from: Data(json.utf8))
        #expect(message.replyTo?.messageId == "b")
        #expect(message.reactions == [MessageReaction(reaction: .heart, fromMe: false)])
    }
}
