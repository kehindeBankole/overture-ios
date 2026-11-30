import SwiftUI

/// The pre-iOS 26 back button: a 44 pt filled circle with chevron.left.
/// iOS 26 uses the system glass back button instead (see `glassBackButton`).
struct FallbackBackButton: View {
    var context: GlassContext = .background
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button { dismiss() } label: {
            Image(systemName: "chevron.left")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(context == .photo ? Color.white : Palette.labelPrimary)
                .frame(width: Metrics.minHit, height: Metrics.minHit)
                .glassOrFill(in: .circle, context: context)
        }
        .buttonStyle(PressScaleButtonStyle())
        .accessibilityLabel("Back")
    }
}
