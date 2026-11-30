import SwiftUI
import UIKit

/// App-wide: a tap anywhere outside a text field closes the keyboard, and the tap still
/// reaches what was tapped (rows, buttons, links). Per-screen `onTapGesture` dismissal blocks
/// list rows and NavigationLinks in Forms, so this lives on the window instead.
/// Screens with their own rule (Chat: tapping Send must keep the keyboard) suspend it.
@MainActor
enum TapOutsideKeyboardDismiss {
    /// Screens currently suspending it (a count, so pushes and pops can overlap).
    static var suspensions = 0
}

extension View {
    /// Installs the window-level tap once (RootView).
    func dismissesKeyboardOnTapOutside() -> some View {
        background { TapOutsideInstaller().frame(width: 0, height: 0) }
    }

    /// For a screen that handles the keyboard itself.
    func suspendsTapOutsideKeyboardDismiss() -> some View {
        onAppear { TapOutsideKeyboardDismiss.suspensions += 1 }
            .onDisappear { TapOutsideKeyboardDismiss.suspensions = max(0, TapOutsideKeyboardDismiss.suspensions - 1) }
    }
}

private struct TapOutsideInstaller: UIViewRepresentable {
    func makeUIView(context: Context) -> InstallerView { InstallerView() }
    func updateUIView(_ uiView: InstallerView, context: Context) {}

    final class InstallerView: UIView, UIGestureRecognizerDelegate {
        private weak var installedWindow: UIWindow?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard let window, window !== installedWindow else { return }
            installedWindow = window
            let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap))
            tap.cancelsTouchesInView = false // the tap still reaches the control underneath
            tap.delegate = self
            window.addGestureRecognizer(tap)
        }

        @objc private func handleTap() {
            installedWindow?.endEditing(true)
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            guard TapOutsideKeyboardDismiss.suspensions == 0 else { return false }
            // Taps in a text field or text view (moving the cursor, switching fields) don't count.
            var view = touch.view
            while let current = view {
                if current is UITextField || current is UITextView { return false }
                view = current.superview
            }
            return true
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            true
        }
    }
}
