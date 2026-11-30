import SwiftUI

/// Settings → Change password. Current, new and confirm. Saving signs out every other device;
/// this one stays signed in with the new session.
struct ChangePasswordScreen: View {
    let model: SettingsModel

    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: Field?
    @State private var current = ""
    @State private var new = ""
    @State private var confirm = ""
    @State private var savedCount = 0
    /// Fields the user has left (or tried to submit), so local errors may show.
    @State private var checkedFields: Set<Field> = []

    private enum Field { case current, new, confirm }

    private var localNewError: String? {
        guard checkedFields.contains(.new), !new.isEmpty, new.count < SettingsModel.minimumPasswordLength else { return nil }
        return String(localized: "Use at least \(SettingsModel.minimumPasswordLength) characters.")
    }

    private var confirmError: String? {
        guard checkedFields.contains(.confirm), !confirm.isEmpty, confirm != new else { return nil }
        return String(localized: "Passwords don't match.")
    }

    private var canSave: Bool {
        !current.isEmpty && new.count >= SettingsModel.minimumPasswordLength && confirm == new && !model.isSaving
    }

    var body: some View {
        Form {
            Section {
                PasswordField(placeholder: "Current password", text: $current, contentType: .password,
                              focus: $focusedField, field: .current)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .new }
            } footer: {
                ErrorFooter(message: model.currentPasswordError)
            }
            .listRowBackground(Palette.surface)

            Section {
                PasswordField(placeholder: "New password", text: $new, contentType: .newPassword,
                              focus: $focusedField, field: .new)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .confirm }
                PasswordField(placeholder: "Confirm new password", text: $confirm, contentType: .newPassword,
                              focus: $focusedField, field: .confirm)
                    .submitLabel(.done)
                    .onSubmit(save)
            } footer: {
                VStack(alignment: .leading, spacing: Metrics.space8) {
                    ErrorFooter(message: model.newPasswordError ?? localNewError)
                    ErrorFooter(message: confirmError)
                    ErrorFooter(message: model.errorMessage)
                    Text("At least 8 characters. Saving logs you out on your other devices.")
                }
            }
            .listRowBackground(Palette.surface)
            .shakeOnError(trigger: model.passwordErrorCount)
        }
        .groupedFormStyle()
        .dismissesKeyboard { focusedField = nil }
        .animation(Motion.quick, value: model.currentPasswordError)
        .animation(Motion.quick, value: model.newPasswordError)
        .navigationTitle("Change password")
        .navigationBarTitleDisplayMode(.large)
        .toolbarRole(.editor)
        .glassBackButton()
        .bottomActions {
            PrimaryButton(title: "Save", isLoading: model.isSaving, action: save)
                .disabled(!canSave)
        }
        .sensoryFeedback(.success, trigger: savedCount)
        .onChange(of: focusedField) { old, _ in
            if let old { checkedFields.insert(old) }
        }
        .onChange(of: current) { model.clearPasswordErrors() }
        .onChange(of: new) { model.clearPasswordErrors() }
        .onAppear {
            model.clearPasswordErrors()
            focusedField = .current
        }
    }

    private func save() {
        checkedFields = [.current, .new, .confirm]
        guard canSave else { return }
        focusedField = nil
        Task {
            if await model.changePassword(current: current, new: new) {
                savedCount += 1
                dismiss()
            }
        }
    }
}
