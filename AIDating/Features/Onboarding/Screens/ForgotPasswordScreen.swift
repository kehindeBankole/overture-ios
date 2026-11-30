import SwiftUI

/// Forgot password, email step. The email comes prefilled from Welcome.
/// The result is the same whether or not an account exists.
struct ForgotPasswordScreen: View {
    @Environment(OnboardingModel.self) private var model
    @FocusState private var isEmailFocused: Bool

    var body: some View {
        @Bindable var model = model
        Form {
            Section {
                TextFieldRow(placeholder: "Email", text: $model.email)
                    .textContentType(.username)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.send)
                    .focused($isEmailFocused)
                    .onSubmit(submit)
                    .listRowBackground(Palette.surface)
            } header: {
                OnboardingSectionHeader(
                    title: "Reset your password",
                    subtitle: "Enter your email and we'll send you a 6-digit code."
                )
            } footer: {
                VStack(alignment: .leading, spacing: Metrics.space8) {
                    ErrorFooter(message: model.errorMessage)
                    Text("If an account uses this email, the code arrives within a minute.")
                }
            }
        }
        .groupedFormStyle()
        .dismissesKeyboard { isEmailFocused = false }
        .authChrome()
        .bottomActions {
            PrimaryButton(title: "Send code", isLoading: model.isSaving, action: submit)
                .disabled(!model.canSendResetCode)
                .animation(Motion.quick, value: model.canSendResetCode)
        }
        .onAppear { if model.email.isEmpty { isEmailFocused = true } }
    }

    private func submit() {
        guard model.canSendResetCode else { return }
        isEmailFocused = false
        Task { await model.sendResetCode() }
    }
}
