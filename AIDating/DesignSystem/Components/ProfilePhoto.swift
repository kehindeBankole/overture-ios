import SwiftUI

/// Shows the person's initials until
/// the photo has loaded, or when there is none. Photos come from `PhotoCache`, so a photo
/// seen before appears immediately, even after its signed link changes.
struct ProfilePhoto: View {
    let url: URL?
    let initials: String
    var cornerRadius: CGFloat = Metrics.radiusCell

    @State private var image: CGImage?

    var body: some View {
        // The photo is an overlay so scaledToFill can't grow the view past its frame.
        Palette.fillSecondary
            .overlay {
                if let image = image ?? url.flatMap(PhotoCache.shared.cached) {
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .scaledToFill()
                } else {
                    InitialsView(initials: initials)
                }
            }
            .clipShape(.rect(cornerRadius: cornerRadius))
            .accessibilityHidden(true)
            .task(id: url.map(PhotoCache.key)) {
                guard let url else {
                    image = nil
                    return
                }
                image = await PhotoCache.shared.image(for: url)
            }
    }
}

/// Serif initials on the photo placeholder.
private struct InitialsView: View {
    let initials: String

    var body: some View {
        Text(initials)
            .font(.system(size: 96, design: .serif))
            .foregroundStyle(Palette.labelSecondary)
            .minimumScaleFactor(0.3)
            .padding(Metrics.space16)
    }
}
