import SwiftUI

/// Onboarding photo slot: 240×300, radius 26.
/// Empty → tap to add. Uploading → dimmed with a progress ring, not tappable.
/// Added → pencil button to change. Failed → dimmed with Try again.
struct PhotoSlotView: View {
    let state: PhotoSlotState
    let onChoose: () -> Void
    let onRetry: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            switch state {
            case .empty:
                Button(action: onChoose) {
                    VStack(spacing: Metrics.space8) {
                        Image(systemName: "plus")
                            .font(.system(size: 28, weight: .light))
                        Text("Add photo")
                            .font(.subheadline)
                    }
                    .foregroundStyle(Palette.labelSecondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Palette.fillSecondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Add photo")
            case .uploading(let photo, let progress):
                LocalPhotoImage(photo: photo)
                    .overlay { dim }
                    .overlay { ProgressRing(progress: progress) }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Uploading your photo")
                    .accessibilityValue(Text(progress, format: .percent.precision(.fractionLength(0))))
            case .added(let source):
                image(source)
                    .overlay(alignment: .bottomTrailing) { changeButton }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Your photo")
                    .accessibilityAction(named: "Change photo", onChoose)
            case .failed(let photo):
                LocalPhotoImage(photo: photo)
                    .overlay { dim }
                    .overlay { retryButton }
            }
        }
        .frame(width: 240, height: 300)
        .clipShape(.rect(cornerRadius: Metrics.radiusCell))
        .animation(Motion.reduced(Motion.standard, reduceMotion), value: state)
    }

    @ViewBuilder
    private func image(_ source: PhotoSource) -> some View {
        switch source {
        case .local(let photo):
            LocalPhotoImage(photo: photo)
        case .remote(let url):
            ProfilePhoto(url: url, initials: "", cornerRadius: 0)
        }
    }

    private var dim: some View {
        Color.black.opacity(0.35)
            .transition(.opacity)
    }

    /// Glass pencil, 36 pt (44 pt hit area), 12 pt in from the bottom-right.
    private var changeButton: some View {
        Button(action: onChoose) {
            Image(systemName: "pencil")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Palette.labelPrimary)
                .frame(width: 36, height: 36)
                .glassOrFill(in: .circle, context: .photo, interactive: true)
                .frame(width: Metrics.minHit, height: Metrics.minHit)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .padding(12 - (Metrics.minHit - 36) / 2)
        .accessibilityLabel("Change photo")
    }

    private var retryButton: some View {
        Button(action: onRetry) {
            Label("Try again", systemImage: "arrow.clockwise")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Palette.labelPrimary)
                .padding(.horizontal, Metrics.space16)
                .frame(minHeight: Metrics.minHit)
                .glassOrFill(in: .capsule, context: .photo, interactive: true)
        }
        .buttonStyle(.plain)
    }
}
