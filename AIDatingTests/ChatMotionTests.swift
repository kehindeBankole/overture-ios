import CoreGraphics
import Testing
@testable import AIDating

struct ChatMotionTests {
    @Test func swipeFollowsTheFingerThenResists() {
        #expect(ChatScreen.rubberBand(-10, limit: 64) == 0)
        #expect(ChatScreen.rubberBand(40, limit: 64) == 40)
        let past = ChatScreen.rubberBand(164, limit: 64)
        #expect(past > 64 && past < 164 - 50)
        // Always moves further with the finger, never jumps back.
        #expect(ChatScreen.rubberBand(300, limit: 64) > past)
    }
}
