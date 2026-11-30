import SwiftUI

/// Dimmed when the selection limit is reached; a tap then shows an error.
struct SelectableChip: View {
    let title: String
    let isSelected: Bool
    var isDimmed = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.footnote.weight(.semibold))
                }
                Text(title)
                    .font(.subheadline)
            }
            .foregroundStyle(isSelected ? Palette.onAccent : Palette.labelPrimary)
            .padding(.horizontal, 14)
            .frame(minHeight: 36)
            .background {
                Capsule().fill(isSelected ? Palette.accent : Palette.surface)
                Capsule().strokeBorder(isSelected ? .clear : Palette.separator, lineWidth: 1)
            }
            .contentShape(.capsule)
        }
        .buttonStyle(PressScaleButtonStyle())
        .opacity(isDimmed ? 0.4 : 1)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
