import SwiftUI

/// A 52 pt row on `surface`: title, optional secondary value, chevron.
struct HomeShortcutRow: View {
    let title: LocalizedStringKey
    let value: Text?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Metrics.space8) {
                Text(title)
                    .foregroundStyle(Palette.labelPrimary)
                Spacer(minLength: Metrics.space8)
                if let value {
                    value.foregroundStyle(Palette.labelSecondary)
                }
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.labelTertiary)
                    .accessibilityHidden(true)
            }
            .font(.body)
            .padding(.horizontal, Metrics.space16)
            .frame(minHeight: Metrics.buttonHeight)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
