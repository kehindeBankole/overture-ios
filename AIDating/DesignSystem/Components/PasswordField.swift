import SwiftUI

/// Password field with a trailing show/hide button.
/// The tap swaps SecureField ↔ TextField with the same binding and content type and keeps
/// keyboard focus. No animation, no haptic. Hidden again when the screen disappears.
struct PasswordField<Field: Hashable>: View {
    let placeholder: LocalizedStringKey
    @Binding var text: String
    var contentType: UITextContentType = .password
    let focus: FocusState<Field?>.Binding
    let field: Field

    @State private var isVisible = false

    var body: some View {
        HStack(spacing: 0) {
            Group {
                if isVisible {
                    TextField(placeholder, text: $text)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } else {
                    SecureField(placeholder, text: $text)
                }
            }
            .textContentType(contentType)
            .focused(focus, equals: field)

            Button {
                let wasFocused = focus.wrappedValue == field
                isVisible.toggle()
                // The swapped-in field is a new view; hand focus back to it.
                if wasFocused { Task { focus.wrappedValue = field } }
            } label: {
                Image(systemName: isVisible ? "eye.slash" : "eye")
                    .foregroundStyle(Palette.labelSecondary)
                    .frame(width: Metrics.minHit, height: Metrics.minHit)
                    .contentShape(.rect)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(isVisible ? "Hide password" : "Show password")
        }
        .onDisappear { isVisible = false }
    }
}
