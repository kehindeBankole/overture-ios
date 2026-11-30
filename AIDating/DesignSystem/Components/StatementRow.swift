import SwiftUI

struct StatementRow: View {
    enum Kind { case will, never }

    let kind: Kind
    let text: LocalizedStringKey

    var body: some View {
        Label {
            Text(text)
                .foregroundStyle(Palette.labelPrimary)
        } icon: {
            Image(systemName: kind == .will ? "checkmark" : "xmark")
                .fontWeight(.semibold)
                .foregroundStyle(kind == .will ? Palette.accent : Palette.labelSecondary)
        }
    }
}
