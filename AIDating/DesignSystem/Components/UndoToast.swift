import SwiftUI

/// A short message with Undo, pinned above the bottom bar for 4 s.
struct UndoToast: View {
    let message: LocalizedStringKey
    let onUndo: () -> Void

    var body: some View {
        HStack(spacing: Metrics.space16) {
            Text(message)
                .font(.subheadline)
                .foregroundStyle(Palette.labelPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button("Undo", action: onUndo)
                .font(.subheadline.weight(.semibold))
                .tint(Palette.accent)
        }
        .padding(.horizontal, Metrics.space16)
        .padding(.vertical, 12)
        .background(Palette.surface, in: .rect(cornerRadius: Metrics.radiusCell))
        .shadow(color: .black.opacity(0.08), radius: 12, y: 4)
        .padding(.horizontal, Metrics.marginSide)
        .accessibilityElement(children: .combine)
        .accessibilityAction(named: "Undo", onUndo)
    }
}
