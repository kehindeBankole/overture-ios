import SwiftUI

/// The tapback bar above a lifted bubble. Surface capsule, 40 pt targets; the current
/// one is filled accent.
struct TapbackBar: View {
    let current: Tapback?
    /// Drives the staggered pop of each icon.
    let isShown: Bool
    let onPick: (Tapback) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(Tapback.allCases.enumerated()), id: \.element) { index, tapback in
                Button { onPick(tapback) } label: {
                    glyph(tapback)
                        .foregroundStyle(current == tapback ? Palette.onAccent : Palette.labelSecondary)
                        .frame(width: 40, height: 40)
                        .background(current == tapback ? Palette.accent : .clear, in: .circle)
                }
                .buttonStyle(PressScaleButtonStyle())
                // Icons pop in one after another, left to right.
                .scaleEffect(isShown || reduceMotion ? 1 : 0.2)
                .animation(
                    reduceMotion ? Motion.crossFade : ChatMotion.pop.delay(isShown ? Double(index) * ChatMotion.tapbackStagger : 0),
                    value: isShown
                )
                .accessibilityLabel(tapback.accessibilityName)
                .accessibilityAddTraits(current == tapback ? .isSelected : [])
            }
        }
        .padding(4)
        .background(Palette.surface, in: .capsule)
        .shadow(color: .black.opacity(0.12), radius: 16, y: 6)
    }

    @ViewBuilder
    private func glyph(_ tapback: Tapback) -> some View {
        if let symbol = tapback.systemImage {
            Image(systemName: symbol).font(.body.weight(.semibold))
        } else {
            Text("HA\nHA")
                .font(.system(size: 9, weight: .heavy))
                .multilineTextAlignment(.center)
                .lineSpacing(-2)
                .accessibilityHidden(true)
        }
    }
}
