import SwiftUI

/// The glass bell (Home toolbar) with an accent badge: white count in Caption with a 2 pt
/// surface ring, top-right. "9+" above 9; hidden at 0.
struct BellButton: View {
    let unreadCount: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "bell")
                .foregroundStyle(Palette.labelPrimary)
                .overlay(alignment: .topTrailing) {
                    if unreadCount > 0 {
                        Text(unreadCount > 9 ? "9+" : "\(unreadCount)")
                            .font(.caption2.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .padding(.horizontal, 5)
                            .frame(minWidth: 18, minHeight: 18)
                            .background(Palette.accent, in: .capsule)
                            .overlay(Capsule().stroke(Palette.surface, lineWidth: 2))
                            .offset(x: 10, y: -8)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .animation(Motion.quick, value: unreadCount)
        }
        .glassToolbarButton()
        .accessibilityLabel(unreadCount > 0 ? "Notifications, \(unreadCount) unread" : "Notifications")
    }
}
