import SwiftUI

/// Long press: the rest of the chat blurs and dims, the bubble lifts (1.03, shadow) in
/// place, the tapback bar sits above it and the menu below. Moves up if the menu would run
/// off the bottom. Tapping outside closes it.
struct MessageFocusOverlay: View {
    let message: ChatMessage
    let hasTail: Bool
    /// The bubble's frame in global coordinates.
    let frame: CGRect
    let maxBubbleWidth: CGFloat
    let onReply: (() -> Void)?
    let onCopy: () -> Void
    let onReport: (() -> Void)?
    let onTapback: ((Tapback) -> Void)?
    /// My current tapback, filled accent in the bar.
    let currentTapback: Tapback?
    let onDismiss: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isShown = false
    @State private var screen: CGRect = .zero
    /// The bubble in this layer's coordinates.
    private var local: CGRect { frame.offsetBy(dx: -screen.minX, dy: -screen.minY) }
    private var size: CGSize { screen.size }

    private let gap: CGFloat = 8
    private let barHeight: CGFloat = 48
    private var menuHeight: CGFloat { CGFloat([onReply != nil, true, onReport != nil].filter { $0 }.count) * 47 }

    /// Moves everything up (negative) when the menu would pass the bottom, down when the bar
    /// would pass the top.
    private var badgeLift: CGFloat { ChatFeatures.tapbacks && !message.reactions.isEmpty ? 18 : 0 }

    private var shift: CGFloat {
        guard size.height > 0 else { return 0 }
        let bottom = local.maxY + gap + menuHeight + 40
        if bottom > size.height { return size.height - bottom }
        let top = local.minY - (onTapback == nil ? 0 : gap + barHeight + badgeLift) - 60
        return top < 0 ? -top : 0
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(Palette.background.opacity(0.35))
                .opacity(isShown ? 1 : 0)
                .contentShape(.rect)
                // The full-screen layer's own frame, in the same (global) space as `frame`.
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { screen = $0 }
                .onTapGesture { close() }
                .accessibilityLabel("Close")
                .accessibilityAddTraits(.isButton)

            Group {
                if let onTapback {
                    TapbackBar(current: currentTapback, isShown: isShown) { tapback in
                        close { onTapback(tapback) }
                    }
                    // Pops out of the bubble's top corner (scale before position, so the
                    // anchor is the bar's own corner, not the screen's).
                    .scaleEffect(isShown || reduceMotion ? 1 : 0.3, anchor: message.fromMe ? .bottomTrailing : .bottomLeading)
                    .opacity(isShown ? 1 : 0)
                    .position(x: barX, y: local.minY + shift - gap - barHeight / 2 - badgeLift)
                }
                ChatBubble(message: message, hasTail: hasTail, maxWidth: maxBubbleWidth)
                    .frame(width: local.width, height: local.height)
                    .overlay(alignment: message.fromMe ? .topLeading : .topTrailing) {
                        if ChatFeatures.tapbacks && !message.reactions.isEmpty {
                            TapbackBadges(reactions: message.reactions)
                                .offset(x: message.fromMe ? -16 : 16, y: -18)
                        }
                    }
                    // Starts at the pressed size (0.97), lifts past 1 with a little overshoot.
                    .scaleEffect(reduceMotion ? 1 : (isShown ? 1.03 : ChatMotion.pressScale))
                    .shadow(color: .black.opacity(isShown ? 0.15 : 0), radius: 12, y: 4)
                    .position(x: local.midX, y: local.midY + (isShown ? shift : 0))
                    .accessibilityHidden(true)
                MessageMenu(
                    onReply: onReply.map { reply in { close(then: reply) } },
                    onCopy: { close(then: onCopy) },
                    onReport: onReport.map { report in { close(then: report) } }
                )
                .scaleEffect(isShown || reduceMotion ? 1 : 0.5, anchor: message.fromMe ? .topTrailing : .topLeading)
                .opacity(isShown ? 1 : 0)
                .position(x: menuX, y: local.maxY + shift + gap + menuHeight / 2)
            }
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(reduceMotion ? Motion.crossFade : ChatMotion.pop) { isShown = true }
        }
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { close() }
    }

    /// Plays the lift backwards (the bubble settles into its place), then removes the layer
    /// and runs the chosen action.
    private func close(then action: (() -> Void)? = nil) {
        guard isShown else { return }
        withAnimation(reduceMotion ? Motion.crossFade : ChatMotion.close) {
            isShown = false
        } completion: {
            action?()
            onDismiss()
        }
    }

    /// Bar and menu line up with the bubble's outer edge, kept on screen.
    private var barX: CGFloat {
        let half: CGFloat = 134
        let x = message.fromMe ? local.maxX - half : local.minX + half
        return clampX(x, half: half)
    }

    private var menuX: CGFloat {
        let half: CGFloat = 125
        let x = message.fromMe ? local.maxX - half : local.minX + half
        return clampX(x, half: half)
    }

    private func clampX(_ x: CGFloat, half: CGFloat) -> CGFloat {
        guard size.width > 0 else { return x }
        return min(max(x, Metrics.marginSide + half), size.width - Metrics.marginSide - half)
    }
}
