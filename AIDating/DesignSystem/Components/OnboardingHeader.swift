import SwiftUI

struct OnboardingHeader: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.space8) {
            Text(title)
                .font(.editorialLargeTitle)
                .foregroundStyle(Palette.labelPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(subtitle)
                .font(.body)
                .foregroundStyle(Palette.labelSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
