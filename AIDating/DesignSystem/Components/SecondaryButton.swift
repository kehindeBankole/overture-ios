import SwiftUI

struct SecondaryButton: View {
    let title: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: Metrics.buttonHeight)
                .contentShape(.rect)
        }
        .secondaryButtonStyle()
    }
}
