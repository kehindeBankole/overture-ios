import SwiftUI

/// "{n} people like you". A count only, never who. Tap → Discover.
struct LikesYouCard: View {
    let count: Int
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .firstTextBaseline, spacing: Metrics.space16) {
                Image(systemName: "heart")
                    .font(.body)
                    .foregroundStyle(Palette.accent)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text("^[\(count) person](inflect: true) like you")
                        .font(.headline)
                        .foregroundStyle(Palette.labelPrimary)
                    Text("Keep exploring. If you like them too, it's a match.")
                        .font(.subheadline)
                        .foregroundStyle(Palette.labelSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .multilineTextAlignment(.leading)
            .padding(.horizontal, Metrics.space24)
            .padding(.vertical, Metrics.space16 + 4)
            .background(Palette.surface, in: .rect(cornerRadius: Metrics.radiusCell))
            .contentShape(.rect)
        }
        .buttonStyle(PressScaleButtonStyle())
        .accessibilityHint("Opens Discover")
    }
}
