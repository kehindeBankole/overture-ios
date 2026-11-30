import SwiftUI

/// Pass, Save and Like. Pass and Like share the width left after Save. The glow values (0…1)
/// light up the matching button while the photo is dragged. Without `onSave` the bar is just
/// Pass and Like.
struct DecisionBar: View {
    var passGlow: Double = 0
    var saveGlow: Double = 0
    var likeGlow: Double = 0
    /// Bumps the heart (`.symbolEffect(.bounce)`) on every Like.
    var likeCount = 0
    let onPass: () -> Void
    var onSave: (() -> Void)?
    let onLike: () -> Void

    var body: some View {
        HStack(spacing: Metrics.space16) {
            Button(action: onPass) {
                Label("Pass", systemImage: "xmark")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .borderedButtonStyle()
            .glow(passGlow, color: Palette.labelPrimary)

            if let onSave {
                Button(action: onSave) {
                    Image(systemName: "bookmark")
                        .font(.system(size: 19, weight: .medium))
                        .foregroundStyle(Palette.labelPrimary)
                        .frame(width: Metrics.buttonHeight, height: Metrics.buttonHeight)
                        .background(Palette.fillSecondary, in: .circle)
                        .contentShape(.circle)
                }
                .buttonStyle(PressScaleButtonStyle())
                .glow(saveGlow, color: Palette.labelPrimary)
                .accessibilityLabel("Save for later")
            }

            Button(action: onLike) {
                Label {
                    Text("Like")
                } icon: {
                    Image(systemName: "heart.fill")
                        .symbolEffect(.bounce, value: likeCount)
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
            }
            .primaryButtonStyle()
            .glow(likeGlow, color: Palette.accent)
        }
    }
}

private extension View {
    func glow(_ amount: Double, color: Color) -> some View {
        self
            .scaleEffect(1 + 0.03 * amount)
            .shadow(color: color.opacity(0.35 * amount), radius: 12 * amount)
    }
}
