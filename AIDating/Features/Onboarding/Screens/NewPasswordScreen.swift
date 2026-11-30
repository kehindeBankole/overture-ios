import SwiftUI

/// Forgot password, new-password step. Field errors appear when a field loses
/// focus or on submit, never while typing. An expired reset shows an alert that returns to the email step.
struct NewPasswordScreen: View {
    @Environment(OnboardingModel.self) private var model
    @FocusState private var focusedField: Field?
    @State private var saveCount = 0
    /// Fields the user has left (or tried to submit), so their errors may show.
    @State private var checkedFields: Set<Field> = []

    private enum Field { case new, confirm }

    var body: some View {
        @Bindable var model = model
        Form {
            Section {
                PasswordField(placeholder: "New password", text: $model.resetNewPassword, contentType: .newPassword,
                              focus: $focusedField, field: .new)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .confirm }
                    .listRowBackground(Palette.surface)
                PasswordField(placeholder: "Confirm password", text: $model.resetConfirmPassword, contentType: .newPassword,
                              focus: $focusedField, field: .confirm)
                    .submitLabel(.done)
                    .onSubmit(submit)
                    .listRowBackground(Palette.surface)
            } header: {
                OnboardingSectionHeader(
                    title: "Choose a new password",
                    subtitle: "You'll use it to log in from now on."
                )
            } footer: {
                VStack(alignment: .leading, spacing: Metrics.space8) {
                    ErrorFooter(message: newPasswordError)
                    ErrorFooter(message: confirmPasswordError)
                    ErrorFooter(message: model.errorMessage)
                    Text("At least 8 characters. Saving logs you out on your other devices. This reset expires 10 minutes after the code is verified.")
                }
                .animation(Motion.quick, value: newPasswordError)
                .animation(Motion.quick, value: confirmPasswordError)
            }
            .shakeOnError(trigger: model.errorCount)
        }
        .groupedFormStyle()
        .dismissesKeyboard { focusedField = nil }
        .authChrome()
        .bottomActions {
            PrimaryButton(title: "Save and log in", isLoading: model.isSaving, action: submit)
                .disabled(!model.canSaveNewPassword)
                .animation(Motion.quick, value: model.canSaveNewPassword)
        }
        .sensoryFeedback(.success, trigger: saveCount)
        .onChange(of: focusedField) { old, _ in
            if let old { checkedFields.insert(old) }
        }
        .alert("This reset has expired. Request a new code.", isPresented: $model.isShowingResetExpired) {
            Button("OK") { model.acknowledgeResetExpired() }
        }
        .onAppear { focusedField = .new }
    }

    /// Server error first, otherwise the local rule once the field has been left.
    private var newPasswordError: String? {
        if let server = model.passwordError { return server }
        guard checkedFields.contains(.new), !SignUpValidation.isValidPassword(model.resetNewPassword) else { return nil }
        return String(localized: "Use at least 8 characters.")
    }

    private var confirmPasswordError: String? {
        if let server = model.confirmPasswordError { return server }
        guard checkedFields.contains(.confirm), model.resetConfirmPassword != model.resetNewPassword else { return nil }
        return String(localized: "Passwords don't match.")
    }

    private func submit() {
        checkedFields = [.new, .confirm]
        guard model.canSaveNewPassword else { return }
        focusedField = nil
        Task {
            await model.saveNewPassword()
            if model.session != nil, model.passwordError == nil, model.errorMessage == nil { saveCount += 1 }
        }
    }
}
