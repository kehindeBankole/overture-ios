import SwiftUI

/// Places the editorial header in a Form section's `header:` slot, aligned with the cell edge,
/// 24 pt above the group. An optional `caption`
/// renders the section's own footnote header (e.g. "It will") under it.
struct OnboardingSectionHeader: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    var caption: LocalizedStringKey?

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.space24) {
            OnboardingHeader(title: title, subtitle: subtitle)
            if let caption {
                Text(caption)
                    .font(.footnote)
                    .foregroundStyle(Palette.labelSecondary)
                    .padding(.horizontal, Metrics.marginSide)
            }
        }
        .textCase(nil)
        // 30 pt below the nav bar puts the title at y 146.
        .listRowInsets(EdgeInsets(top: 30, leading: 0, bottom: caption == nil ? Metrics.space24 : Metrics.space8, trailing: 0))
    }
}
