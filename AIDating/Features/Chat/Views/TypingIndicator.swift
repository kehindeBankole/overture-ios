import SwiftUI

/// "They're typing": their bubble with 3 dots pulsing in sequence (0.6 s, 0.2 s apart).
/// Static dots under Reduce Motion. Shown only when `ChatFeatures.typingIndicator` is on.
struct TypingIndicator: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            HStack(spacing: 5) {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .fill(Palette.labelSecondary)
                        .frame(width: 8, height: 8)
                        .opacity(reduceMotion ? 0.6 : Self.opacity(at: time, index: index))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .padding(.leading, BubbleShape.tailInset)
            .background(Palette.fillSecondary, in: BubbleShape(isMine: false, hasTail: true))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityLabel("Typing")
    }

    /// A 0.6 s loop per dot, each 0.2 s behind the one before.
    static func opacity(at time: TimeInterval, index: Int) -> Double {
        let phase = (time - Double(index) * 0.2).truncatingRemainder(dividingBy: 0.6) / 0.6
        return 0.35 + 0.65 * (0.5 + 0.5 * sin(phase * 2 * .pi))
    }
}
