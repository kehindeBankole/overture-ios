import SwiftUI

/// A spinner that appears only after 300 ms, so fast loads never flash.
struct DelayedProgressView: View {
    @State private var isVisible = false

    var body: some View {
        ProgressView()
            .opacity(isVisible ? 1 : 0)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .task {
                try? await Task.sleep(for: .milliseconds(300))
                withAnimation(Motion.quick) { isVisible = true }
            }
    }
}
