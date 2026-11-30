import SwiftUI

/// A small "Copied" capsule after Copy.
struct CopiedHUD: View {
    var body: some View {
        Label("Copied", systemImage: "checkmark")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Palette.labelPrimary)
            .padding(.horizontal, Metrics.space16)
            .padding(.vertical, 10)
            .background(Palette.surface, in: .capsule)
            .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
            .accessibilityAddTraits(.isStaticText)
    }
}
