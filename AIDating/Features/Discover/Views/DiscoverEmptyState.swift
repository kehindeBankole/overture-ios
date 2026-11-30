import SwiftUI

/// Discover empty state. With people to bring back (`passedCount > 0`) it offers
/// "See people you passed"; otherwise no button. Pull down to check for new people.
struct DiscoverEmptyState: View {
    let canLookAgain: Bool
    let isLoading: Bool
    let errorMessage: String?
    let onLookAgain: () -> Void
    let onRefresh: () async -> Void

    @State private var isVisible = false

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.space8) {
                Image(systemName: "person.2")
                    .font(.system(size: 48))
                    .foregroundStyle(Palette.labelTertiary)
                    .symbolEffect(.pulse, options: .nonRepeating, value: isVisible)
                    .padding(.bottom, Metrics.space8)
                    .fadeUp(isVisible: isVisible, index: 0)
                    .accessibilityHidden(true)
                Text(canLookAgain ? "You've seen everyone new" : "No one new right now")
                    .font(.editorialTitle)
                    .foregroundStyle(Palette.labelPrimary)
                    .fadeUp(isVisible: isVisible, index: 1)
                Text(canLookAgain
                     ? "New people join every day. Meanwhile, you can look again at people you passed on."
                     : "You've seen everyone who fits what you're looking for. New people join every day, and they'll appear here when they do.")
                    .font(.callout)
                    .foregroundStyle(Palette.labelSecondary)
                    .fadeUp(isVisible: isVisible, index: 2)

                if canLookAgain {
                    PrimaryButton(title: "See people you passed", isLoading: isLoading, action: onLookAgain)
                        .padding(.top, Metrics.space24)
                        .fadeUp(isVisible: isVisible, index: 3)
                    if let errorMessage {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundStyle(Palette.destructive)
                            .transition(.opacity)
                    }
                    Text("People you liked, saved or blocked won't come back.")
                        .font(.footnote)
                        .foregroundStyle(Palette.labelSecondary)
                        .fadeUp(isVisible: isVisible, index: 4)
                }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: 340)
            .padding(.horizontal, Metrics.marginSide)
            .containerRelativeFrame(.vertical, alignment: .center) { length, _ in length * 0.85 }
            .frame(maxWidth: .infinity)
            .animation(Motion.quick, value: errorMessage)
        }
        .softScrollEdges()
        .refreshable { await onRefresh() }
        .onAppear { isVisible = true }
    }
}
