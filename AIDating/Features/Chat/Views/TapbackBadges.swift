import SwiftUI

/// Tapbacks on a bubble: 30 pt badges with a 2 pt background ring on the top outer corner.
/// Theirs: accent glyph on fillSecondary. Mine: white glyph on accent. Pops in from 0.5.
struct TapbackBadges: View {
    let reactions: [MessageReaction]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(reactions.sorted { !$0.fromMe && $1.fromMe }.enumerated()), id: \.element) { index, reaction in
                badge(reaction)
                    .offset(x: CGFloat(index) * 12, y: CGFloat(index) * -2)
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.5).combined(with: .opacity))
            }
        }
        .animation(reduceMotion ? Motion.crossFade : .spring(bounce: 0.4), value: reactions)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(reactions.map { $0.fromMe ? String(localized: "You: \($0.reaction.accessibilityName)") : $0.reaction.accessibilityName }.joined(separator: ", "))
    }

    private func badge(_ reaction: MessageReaction) -> some View {
        Group {
            if let symbol = reaction.reaction.systemImage {
                Image(systemName: symbol).font(.caption.weight(.bold))
            } else {
                Text("HA\nHA")
                    .font(.system(size: 7, weight: .heavy))
                    .multilineTextAlignment(.center)
                    .lineSpacing(-2)
            }
        }
        .foregroundStyle(reaction.fromMe ? Palette.onAccent : Palette.accent)
        .frame(width: 30, height: 30)
        .background(reaction.fromMe ? Palette.accent : Palette.fillSecondary, in: .circle)
        .overlay { Circle().strokeBorder(Palette.background, lineWidth: 2) }
    }
}
