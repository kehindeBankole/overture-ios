import SwiftUI

/// A glass circle on the photo while swiping: heart.fill in accent (Like), xmark (Pass) or
/// bookmark.fill (Save, swipe up).
struct SwipeIndicatorView: View {
    let indicator: SwipeIndicator

    private var symbol: String {
        switch indicator.decision {
        case .like: "heart.fill"
        case .pass: "xmark"
        case .save: "bookmark.fill"
        }
    }

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 28, weight: .semibold))
            .foregroundStyle(indicator.decision == .like ? Palette.accent : Palette.labelPrimary)
            .frame(width: 80, height: 80)
            .glassOrFill(in: .circle, context: .photo)
            .opacity(indicator.opacity)
            .accessibilityHidden(true)
    }
}
