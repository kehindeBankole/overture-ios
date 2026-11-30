import SwiftUI

/// Placeholder for a tab that isn't built yet.
struct ComingSoonScreen<Actions: View>: View {
    let title: LocalizedStringKey
    let systemImage: String
    @ViewBuilder var actions: Actions

    var body: some View {
        ContentUnavailableView {
            Label {
                Text(title).font(.editorialTitle)
            } icon: {
                Image(systemName: systemImage)
            }
        } description: {
            Text("Coming soon.")
        } actions: {
            actions
        }
        .foregroundStyle(Palette.labelPrimary)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.background)
    }
}

extension ComingSoonScreen where Actions == EmptyView {
    init(title: LocalizedStringKey, systemImage: String) {
        self.init(title: title, systemImage: systemImage) { EmptyView() }
    }
}
