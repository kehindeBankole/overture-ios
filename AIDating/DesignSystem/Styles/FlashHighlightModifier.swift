import SwiftUI

/// After a save, the changed part briefly highlights: accentMuted at 15 % that fades over
/// 600 ms. Fires when `trigger` changes and `isActive`.
struct FlashHighlightModifier: ViewModifier {
    let isActive: Bool
    let trigger: Int

    @State private var opacity: Double = 0

    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Palette.accentMuted.opacity(opacity))
                    .padding(-Metrics.space8)
            }
            .onChange(of: trigger) {
                guard isActive else { return }
                opacity = 0.15
                withAnimation(.easeOut(duration: 0.6).delay(0.25)) { opacity = 0 }
            }
    }
}

extension View {
    func flashHighlight(isActive: Bool, trigger: Int) -> some View {
        modifier(FlashHighlightModifier(isActive: isActive, trigger: trigger))
    }
}
