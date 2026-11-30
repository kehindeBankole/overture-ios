import SwiftUI

/// Content-unavailable state: the icon fades in, then the title and description; the symbol
/// pulses once. Pull down to refresh.
struct EmptyStateView: View {
    let systemImage: String
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    let onRefresh: () async -> Void

    @State private var isVisible = false

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.space8) {
                Image(systemName: systemImage)
                    .font(.system(size: 48))
                    .foregroundStyle(Palette.labelTertiary)
                    .symbolEffect(.pulse, options: .nonRepeating, value: isVisible)
                    .padding(.bottom, Metrics.space8)
                    .fadeUp(isVisible: isVisible, index: 0)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.editorialTitle)
                    .foregroundStyle(Palette.labelPrimary)
                    .fadeUp(isVisible: isVisible, index: 1)
                Text(message)
                    .font(.callout)
                    .foregroundStyle(Palette.labelSecondary)
                    .fadeUp(isVisible: isVisible, index: 2)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: 320)
            .padding(.horizontal, Metrics.marginSide)
            .containerRelativeFrame(.vertical, alignment: .center) { length, _ in length * 0.8 }
            .frame(maxWidth: .infinity)
        }
        .softScrollEdges()
        .refreshable { await onRefresh() }
        .onAppear { isVisible = true }
    }
}
