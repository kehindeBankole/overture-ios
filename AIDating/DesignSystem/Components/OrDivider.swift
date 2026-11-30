import SwiftUI

struct OrDivider: View {
    var body: some View {
        HStack(spacing: 12) {
            line
            Text("or")
                .font(.footnote)
                .foregroundStyle(Palette.labelSecondary)
            line
        }
        .accessibilityHidden(true)
    }

    private var line: some View {
        Rectangle()
            .fill(Palette.separator)
            .frame(height: 1)
    }
}
