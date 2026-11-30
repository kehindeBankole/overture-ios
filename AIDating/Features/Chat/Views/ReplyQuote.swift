import SwiftUI

/// The quoted message above a reply bubble: small and faded (Footnote, 60 %), with a thin
/// connector down to the reply. A tap scrolls to the original.
struct ReplyQuote: View {
    let preview: ReplyPreview
    /// The reply is mine: quote and connector sit on the right.
    let isMine: Bool
    let onTap: () -> Void

    var body: some View {
        VStack(alignment: isMine ? .trailing : .leading, spacing: 0) {
            Button(action: onTap) {
                Text(preview.text)
                    .font(.footnote)
                    .foregroundStyle(Palette.labelPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .overlay {
                        RoundedRectangle(cornerRadius: 14).strokeBorder(Palette.separator, lineWidth: 1)
                    }
            }
            .buttonStyle(.plain)
            Rectangle()
                .fill(Palette.separator)
                .frame(width: 1.5, height: 6)
                .padding(.horizontal, 20)
        }
        .opacity(0.6)
        .padding(isMine ? .trailing : .leading, BubbleShape.tailInset)
        .accessibilityLabel("Reply to: \(preview.text)")
        .accessibilityHint("Shows the original message.")
    }
}
