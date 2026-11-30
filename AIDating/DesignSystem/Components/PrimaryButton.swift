import SwiftUI

/// Shows a spinner in place while `isLoading`, keeping the same size so nothing jumps.
struct PrimaryButton: View {
    let title: LocalizedStringKey
    var isLoading = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Text(title)
                    .font(.headline)
                    .opacity(isLoading ? 0 : 1)
                if isLoading {
                    ProgressView()
                        .tint(Palette.onAccent)
                }
            }
            // Height comes from `.controlSize(.large)`: 22 pt label + system padding ≈ 52 pt.
            .frame(maxWidth: .infinity)
        }
        .primaryButtonStyle()
        .disabled(isLoading)
        .animation(Motion.quick, value: isLoading)
    }
}

#Preview {
    VStack {
        PrimaryButton(title: "Continue") {}
        PrimaryButton(title: "Continue", isLoading: true) {}
        PrimaryButton(title: "Continue") {}.disabled(true)
    }
    .padding()
    .background(Palette.background)
}
