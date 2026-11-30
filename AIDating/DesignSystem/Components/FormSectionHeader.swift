import SwiftUI

struct FormSectionHeader: View {
    let title: LocalizedStringKey

    init(_ title: LocalizedStringKey) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.footnote)
            .foregroundStyle(Palette.labelSecondary)
            .textCase(nil)
    }
}
