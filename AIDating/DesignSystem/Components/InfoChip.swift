import SwiftUI

/// A read-only chip with an optional symbol.
struct InfoChip: View {
    let text: String
    var systemImage: String?

    var body: some View {
        HStack(spacing: 6) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.footnote)
                    .foregroundStyle(Palette.labelSecondary)
            }
            Text(text)
                .font(.subheadline)
                .foregroundStyle(Palette.labelPrimary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Palette.fillSecondary, in: .capsule)
    }
}
