import SwiftUI

/// Sheet chrome. iOS 26 gives partial sheets Liquid Glass for free, so we leave the
/// background alone there; iOS 18–25 gets the surface token and the 38 pt radius.
struct SheetStyleModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content
                .presentationDragIndicator(.visible)
        } else {
            content
                .presentationDragIndicator(.visible)
                .presentationBackground(Palette.surface)
                .presentationCornerRadius(Metrics.radiusSheet)
        }
    }
}

extension View {
    func sheetStyle() -> some View { modifier(SheetStyleModifier()) }
}
