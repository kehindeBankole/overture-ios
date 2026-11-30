import SwiftUI

struct ErrorFooter: View {
    let message: String?

    var body: some View {
        if let message {
            Text(message)
                .font(.footnote)
                .foregroundStyle(Palette.destructive)
                .transition(.opacity)
                .accessibilityLabel("Error: \(message)")
        }
    }
}
