import SwiftUI

/// insetGrouped Form on the warm `background` token, with `surface` cells. Rows pass under
/// the nav bar and pinned buttons with the soft scroll-edge blur (as on onboarding).
struct GroupedFormModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
            .background(Palette.background)
            .listSectionSpacing(Metrics.space16)
            .environment(\.defaultMinListRowHeight, Metrics.buttonHeight)
            .softScrollEdges()
            // The navigation container's own background (system white/black) shows behind the
            // keyboard's rounded corners; paint it with the app color, as on onboarding.
            .containerBackground(Palette.background, for: .navigation)
    }
}

extension View {
    func groupedFormStyle() -> some View { modifier(GroupedFormModifier()) }
}
