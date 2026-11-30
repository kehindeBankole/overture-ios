import Foundation
import Testing
@testable import AIDating

struct ChatTranscriptTests {
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)

    private static func message(_ text: String, mine: Bool, at seconds: TimeInterval, status: ChatMessage.Status = .sent) -> ChatMessage {
        ChatMessage(serverId: text, clientMessageId: nil, text: text, fromMe: mine, sentAt: start.addingTimeInterval(seconds), status: status)
    }

    @Test func sameSenderWithin60SecondsGroupsWithTailOnLast() {
        let rows = ChatTranscript.rows([
            Self.message("a", mine: false, at: 0),
            Self.message("b", mine: false, at: 30),
            Self.message("c", mine: true, at: 40),
            Self.message("d", mine: true, at: 200),
        ])
        #expect(rows.map(\.isGroupStart) == [true, false, true, true])
        #expect(rows.map(\.hasTail) == [false, true, true, true])
    }

    @Test func timeHeaderAtTopAndAfterAnHourGap() {
        let rows = ChatTranscript.rows([
            Self.message("a", mine: false, at: 0),
            Self.message("b", mine: false, at: 600),
            Self.message("c", mine: false, at: 600 + 3601),
        ])
        #expect(rows[0].timestamp != nil)
        #expect(rows[1].timestamp == nil)
        #expect(rows[2].timestamp != nil)
        // A time header breaks the group.
        #expect(rows[1].hasTail)
        #expect(rows[2].isGroupStart)
    }

    @Test func onlyMyLastMessageIsMarked() {
        let rows = ChatTranscript.rows([
            Self.message("a", mine: true, at: 0),
            Self.message("b", mine: true, at: 10),
            Self.message("c", mine: false, at: 20),
        ])
        #expect(rows.map(\.isMyLast) == [false, true, false])
    }

    @Test func emptyTranscriptHasNoRows() {
        #expect(ChatTranscript.rows([]).isEmpty)
    }
}
