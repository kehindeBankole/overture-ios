import SwiftUI

/// The menu under a lifted bubble: Reply · Copy (· Report message once reporting exists).
struct MessageMenu: View {
    let onReply: (() -> Void)?
    let onCopy: () -> Void
    let onReport: (() -> Void)?

    var body: some View {
        VStack(spacing: 0) {
            if let onReply {
                item("Reply", systemImage: "arrowshape.turn.up.left", action: onReply)
                Divider().overlay(Palette.separator)
            }
            item("Copy", systemImage: "doc.on.doc", action: onCopy)
            if let onReport {
                Divider().overlay(Palette.separator)
                item("Report message", systemImage: "flag", role: .destructive, action: onReport)
            }
        }
        .frame(width: 250)
        .background(Palette.surface, in: .rect(cornerRadius: 14))
        .shadow(color: .black.opacity(0.12), radius: 20, y: 8)
    }

    private func item(_ title: LocalizedStringKey, systemImage: String, role: ButtonRole? = nil, action: @escaping () -> Void) -> some View {
        Button(role: role, action: action) {
            HStack {
                Text(title)
                Spacer()
                Image(systemName: systemImage)
            }
            .font(.body)
            .foregroundStyle(role == .destructive ? Palette.destructive : Palette.labelPrimary)
            .padding(.horizontal, Metrics.space16)
            .frame(height: 46)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
