import SwiftUI

/// The name on the Discover photo (App Store card style): a black gradient over
/// the bottom 40 % and, 20 pt in from the left and bottom, "{name}, {age}" (serif Title) and
/// the area (Subheadline, 85 %). White, one line each. Above `.accessibility1` only the name.
/// Lives inside the photo, so it is clipped by the corners and moves with the photo.
struct PhotoNameOverlay: View {
    let person: PersonCard
    /// Discover: serif Title, 20 pt in, gradient over 40 %. Carousel cards use smaller values.
    var nameFont: Font = .system(.title, design: .serif)
    var areaFont: Font = .subheadline
    var inset: CGFloat = 20
    var gradientFraction: CGFloat = 0.4
    /// Carousel cards show the first name only.
    var showsAge = true
    var showsArea = true

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var area: String? { ProfileDetails.present(person.details.area) }

    var body: some View {
        GeometryReader { proxy in
            VStack(alignment: .leading, spacing: 2) {
                Spacer(minLength: 0)
                Text(showsAge ? "\(person.displayName), \(person.age)" : person.displayName)
                    .font(nameFont)
                    .lineLimit(1)
                    .truncationMode(.tail)
                if showsArea, let area, dynamicTypeSize <= .accessibility1 {
                    Text(area)
                        .font(areaFont)
                        .opacity(0.85)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
            .foregroundStyle(.white)
            .padding(inset)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            .background(alignment: .bottom) {
                LinearGradient(colors: [.black.opacity(0), .black.opacity(0.6)], startPoint: .top, endPoint: .bottom)
                    .frame(height: proxy.size.height * gradientFraction)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true) // the photo button carries "{name}, {age}, {area}"
    }
}
