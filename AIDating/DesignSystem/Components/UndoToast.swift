import SwiftUI

/// A short message pinned above the bottom bar for 4 s, with Undo when there's something to undo.
struct UndoToast: View {
    private let message: Text
    private let onUndo: (() -> Void)?

    init(message: LocalizedStringKey, onUndo: (() -> Void)? = nil) {
        self.message = Text(message)
        self.onUndo = onUndo
    }

    /// An already-localized message (built by a model).
    init(verbatim message: String, onUndo: (() -> Void)? = nil) {
        self.message = Text(verbatim: message)
        self.onUndo = onUndo
    }

    var body: some View {
        HStack(spacing: Metrics.space16) {
            message
                .font(.subheadline)
                .foregroundStyle(Palette.labelPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let onUndo {
                Button("Undo", action: onUndo)
                    .font(.subheadline.weight(.semibold))
                    .tint(Palette.accent)
            }
        }
        .padding(.horizontal, Metrics.space16)
        .padding(.vertical, 12)
        .background(Palette.surface, in: .rect(cornerRadius: Metrics.radiusCell))
        .shadow(color: .black.opacity(0.08), radius: 12, y: 4)
        .padding(.horizontal, Metrics.marginSide)
        .accessibilityElement(children: .combine)
        .modifier(UndoAction(onUndo: onUndo))
    }
}

private struct UndoAction: ViewModifier {
    let onUndo: (() -> Void)?

    func body(content: Content) -> some View {
        if let onUndo {
            content.accessibilityAction(named: "Undo", onUndo)
        } else {
            content
        }
    }
}
