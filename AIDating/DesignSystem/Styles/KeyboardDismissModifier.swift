import SwiftUI

/// Closes the keyboard when the user taps empty space or drags the content down.
/// The tap is attached to the container, so child controls (fields, buttons, rows) keep
/// their own taps: SwiftUI gives the innermost gesture priority.
struct KeyboardDismissModifier: ViewModifier {
    let dismiss: () -> Void

    func body(content: Content) -> some View {
        content
            .scrollDismissesKeyboard(.interactively)
            // A background gesture, not a control: there's no Button to put this on.
            .onTapGesture(perform: dismiss)
    }
}

extension View {
    /// `dismiss` should clear the screen's `@FocusState`.
    func dismissesKeyboard(_ dismiss: @escaping () -> Void) -> some View {
        modifier(KeyboardDismissModifier(dismiss: dismiss))
    }
}
