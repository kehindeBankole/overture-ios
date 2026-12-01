import SwiftUI

/// One transcript row: optional time header, a reply quote, the bubble with its
/// tapbacks, and under your last message "Sent" (or "Not sent. Tap to try again.").
/// `reveal` (0…`timeColumn`) slides the row left to show the time on the right.
struct ChatMessageRow: View {
    static let timeColumn: CGFloat = 64

    let row: ChatRow
    let senderName: String
    let maxBubbleWidth: CGFloat
    let reveal: CGFloat
    /// The bubble is lifted in the long-press overlay: hide this copy.
    let isLifted: Bool
    /// Scrolled to from a reply quote: flash once.
    let isFlashed: Bool
    let onRetry: () -> Void
    let onLongPress: (CGRect) -> Void
    let onCopy: () -> Void
    let onReply: (() -> Void)?
    let onReact: ((Tapback) -> Void)?
    let onQuoteTap: (String) -> Void
    /// Their messages only, once sent: Report message.
    var onReport: (() -> Void)? = nil

    @State private var bubbleFrame: CGRect = .zero
    @State private var isPressing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var message: ChatMessage { row.message }
    private var hasBadges: Bool { ChatFeatures.tapbacks && !message.reactions.isEmpty }

    var body: some View {
        VStack(spacing: 0) {
            if let timestamp = row.timestamp {
                Text(ChatTranscript.header(timestamp))
                    .font(.footnote)
                    .foregroundStyle(Palette.labelSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, Metrics.space16)
                    .padding(.bottom, Metrics.space8)
            }
            VStack(alignment: message.fromMe ? .trailing : .leading, spacing: 4) {
                if ChatFeatures.replies, let quote = message.replyTo {
                    ReplyQuote(preview: quote, isMine: message.fromMe) { onQuoteTap(quote.messageId) }
                        .frame(maxWidth: maxBubbleWidth, alignment: message.fromMe ? .trailing : .leading)
                        .padding(.bottom, -4)
                }
                bubble
                status
            }
            .frame(maxWidth: .infinity, alignment: message.fromMe ? .trailing : .leading)
            .overlay(alignment: .trailing) {
                Text(message.sentAt.formatted(date: .omitted, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(Palette.labelSecondary)
                    .fixedSize()
                    .offset(x: Self.timeColumn)
                    .opacity(reveal / Self.timeColumn)
                    .accessibilityHidden(true)
            }
            .offset(x: -reveal)
        }
        .padding(.top, topSpacing)
    }

    private var topSpacing: CGFloat {
        let base: CGFloat = row.timestamp == nil ? (row.isGroupStart ? Metrics.space8 : 2) : 0
        // Badges sit 14 pt above the bubble.
        return base + (hasBadges ? 14 : 0)
    }

    private var bubble: some View {
        ChatBubble(message: message, hasTail: row.hasTail, maxWidth: maxBubbleWidth)
            .brightness(isFlashed ? -0.12 : 0)
            .animation(Motion.standard, value: isFlashed)
            .overlay(alignment: message.fromMe ? .topLeading : .topTrailing) {
                if hasBadges {
                    TapbackBadges(reactions: message.reactions)
                        .offset(x: message.fromMe ? -16 : 16, y: -18)
                }
            }
            // Touch-down dip (0.97) while the long press builds, as in Messages.
            .scaleEffect(isPressing && !reduceMotion ? ChatMotion.pressScale : 1)
            .animation(ChatMotion.press, value: isPressing)
            .opacity(isLifted ? 0 : (message.status == .sending ? 0.6 : 1))
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { bubbleFrame = $0 }
            .contentShape(.rect)
            .onTapGesture {
                if message.status == .failed { onRetry() }
            }
            .onLongPressGesture(minimumDuration: 0.35) {
                isPressing = false
                onLongPress(bubbleFrame)
            } onPressingChanged: { pressing in
                isPressing = pressing
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityText)
            .accessibilityAddTraits(message.status == .failed ? .isButton : [])
            .accessibilityAction(named: "Copy", onCopy)
            .accessibilityActions {
                if let onReply {
                    Button("Reply", action: onReply)
                }
                if let onReport {
                    Button("Report message", action: onReport)
                }
                if let onReact {
                    ForEach(Tapback.allCases, id: \.self) { tapback in
                        Button(tapback.accessibilityName) { onReact(tapback) }
                    }
                }
            }
    }

    private var accessibilityText: String {
        let sender = message.fromMe ? String(localized: "You") : senderName
        var parts = [sender, message.text, message.sentAt.formatted(date: .omitted, time: .shortened)]
        if hasBadges {
            parts.append(message.reactions.map { $0.fromMe ? String(localized: "You: \($0.reaction.accessibilityName)") : $0.reaction.accessibilityName }.joined(separator: ", "))
        }
        return parts.joined(separator: ", ")
    }

    @ViewBuilder
    private var status: some View {
        if message.status == .failed {
            Button(action: onRetry) {
                Label("Not sent. Tap to try again.", systemImage: "exclamationmark.circle")
                    .font(.caption)
                    .foregroundStyle(Palette.destructive)
            }
            .buttonStyle(.plain)
            .padding(.trailing, BubbleShape.tailInset)
        } else if row.isMyLast && message.status == .sent {
            Text("Sent")
                .font(.caption)
                .foregroundStyle(Palette.labelSecondary)
                .padding(.trailing, BubbleShape.tailInset)
                .transition(.opacity)
        }
    }
}
