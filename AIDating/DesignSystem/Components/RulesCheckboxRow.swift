import SwiftUI

/// A toggle button (circle ↔ checkmark.circle.fill) plus a
/// separate "Community Rules" link that opens the rules sheet. 44 pt tall.
struct RulesCheckboxRow: View {
    @Binding var isOn: Bool
    let onShowRules: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button {
                isOn.toggle()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                        .font(.title2)
                        .foregroundStyle(isOn ? Palette.accent : Palette.labelTertiary)
                        .contentTransition(.symbolEffect(.replace))
                    Text("I agree to the")
                        .font(.subheadline)
                        .foregroundStyle(Palette.labelPrimary)
                }
                .frame(minHeight: Metrics.minHit)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("I agree to the Community Rules")
            .accessibilityAddTraits(.isToggle)
            .accessibilityValue(isOn ? "On" : "Off")
            .sensoryFeedback(.selection, trigger: isOn)

            Button(action: onShowRules) {
                Text("Community Rules")
                    .font(.subheadline)
                    .underline()
                    .foregroundStyle(Palette.accent)
                    .frame(minHeight: Metrics.minHit)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens the rules")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
