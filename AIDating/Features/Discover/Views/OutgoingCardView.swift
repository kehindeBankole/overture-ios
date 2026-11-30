import SwiftUI

/// Animates an `OutgoingCard` off the page, then calls `onFinished`.
struct OutgoingCardView<Content: View>: View {
    let outgoing: OutgoingCard
    let deckWidth: CGFloat
    let content: Content
    let onFinished: () -> Void

    @State private var isGone = false

    private var direction: CGFloat { outgoing.decision == .like ? 1 : -1 }

    private var offset: CGSize {
        guard isGone else { return CGSize(width: outgoing.startX, height: outgoing.startY) }
        switch outgoing.style {
        case .swipe: return CGSize(width: direction * deckWidth * 1.5, height: 0)
        case .button: return CGSize(width: outgoing.startX + direction * 160, height: 0)
        case .save(let target): return target
        case .fade: return CGSize(width: outgoing.startX, height: outgoing.startY)
        }
    }

    private var rotation: Double {
        switch outgoing.style {
        case .fade, .save: 0
        case .swipe: isGone ? direction * 12 : DiscoverScreen.tilt(for: outgoing.startX, width: deckWidth)
        case .button: DiscoverScreen.tilt(for: offset.width, width: deckWidth)
        }
    }

    private var scale: CGFloat {
        if case .save = outgoing.style, isGone { return 0.15 }
        return 1
    }

    private var opacity: Double {
        guard isGone else { return 1 }
        return outgoing.style == .swipe ? 1 : 0
    }

    private var animation: Animation {
        switch outgoing.style {
        case .swipe: .spring(duration: 0.3, bounce: 0)
        case .button: .easeOut(duration: 0.18)
        case .save: .snappy(duration: 0.2)
        case .fade: Motion.crossFade
        }
    }

    var body: some View {
        content
            .rotationEffect(.degrees(rotation), anchor: DiscoverScreen.tiltAnchor)
            .scaleEffect(scale)
            .offset(offset)
            .opacity(opacity)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onAppear {
                withAnimation(animation) {
                    isGone = true
                } completion: {
                    onFinished()
                }
            }
    }
}
