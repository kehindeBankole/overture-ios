import SwiftUI

/// The chat bubble itself: mine accent with white text, theirs fillSecondary. `.body`,
/// 12 × 7 padding, at most `maxWidth` wide. Also drawn lifted in the long-press overlay.
struct ChatBubble: View {
    let message: ChatMessage
    let hasTail: Bool
    let maxWidth: CGFloat

    var body: some View {
        MaxWidthLayout(maxWidth: maxWidth) {
            content
        }
    }

    private var content: some View {
        Text(message.text)
            .font(.body)
            .foregroundStyle(message.fromMe ? Palette.onAccent : Palette.labelPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            // Room for the tail on the outer side.
            .padding(message.fromMe ? .trailing : .leading, BubbleShape.tailInset)
            .background(
                message.fromMe ? Palette.accent : Palette.fillSecondary,
                in: BubbleShape(isMine: message.fromMe, hasTail: hasTail)
            )
    }
}
