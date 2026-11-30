import SwiftUI

/// The account is created here, once, with the name and date of
/// birth from the previous screens. After 201 the stack is replaced with Gender.
struct SignUpScreen: View {
    @Environment(OnboardingModel.self) private var model
    @FocusState private var focusedField: Field?
    @State private var isShowingRules = false
    @State private var isPickingCountry = false
    @State private var hasAutoFocused = false

    private enum Field { case email, password }

    var body: some View {
        @Bindable var model = model
        Form {
            Section {
                // A plain Button, not a NavigationLink: row selection is blocked by the screen's
                // tap-to-dismiss-keyboard gesture.
                Button {
                    focusedField = nil
                    isPickingCountry = true
                } label: {
                    LabeledContent("Country") {
                        HStack(spacing: 6) {
                            Text(model.country.map { CountryCatalog.name(for: $0) } ?? String(localized: "Choose"))
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Palette.labelTertiary)
                                .accessibilityHidden(true)
                        }
                    }
                    .foregroundStyle(Palette.labelPrimary)
                    .contentShape(.rect)
                }
                // Plain style keeps the tap on the button; a default-style button in a Form becomes
                // a row action, which the tap-to-dismiss-keyboard gesture would block.
                .buttonStyle(.plain)
                .listRowBackground(Palette.surface)
            } header: {
                OnboardingSectionHeader(
                    title: "Create your account",
                    subtitle: "The last step before your profile. You'll log in with this email."
                )
            } footer: {
                VStack(alignment: .leading, spacing: Metrics.space8) {
                    ErrorFooter(message: model.countryError)
                    Text("Set from your phone's region. Tap to change it.")
                }
            }

            Section {
                TextFieldRow(placeholder: "Email", text: $model.email)
                    .textContentType(.username)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.next)
                    .focused($focusedField, equals: .email)
                    .onSubmit { focusedField = .password }
                    .listRowBackground(rowBackground(for: .email))
                PasswordField(placeholder: "Password", text: $model.newPassword, contentType: .newPassword,
                              focus: $focusedField, field: .password)
                    .submitLabel(.done)
                    .onSubmit { focusedField = nil }
                    .listRowBackground(rowBackground(for: .password))
            } footer: {
                VStack(alignment: .leading, spacing: Metrics.space8) {
                    ErrorFooter(message: model.emailError ?? model.passwordError)
                    if model.isEmailTaken {
                        Button("Log in instead") {
                            focusedField = nil
                            model.logInInstead()
                        }
                        .font(.footnote.weight(.semibold))
                        .tint(Palette.accent)
                        .frame(minHeight: Metrics.minHit, alignment: .leading)
                        .contentShape(.rect)
                    }
                    Text("At least 8 characters. We never share your email.")
                }
            }
            .shakeOnError(trigger: model.errorCount)

            Section {
                RulesCheckboxRow(isOn: $model.hasAgreedToRules) { isShowingRules = true }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 0, leading: Metrics.marginSide, bottom: 0, trailing: Metrics.marginSide))
            } footer: {
                ErrorFooter(message: model.errorMessage)
            }
        }
        .groupedFormStyle()
        .dismissesKeyboard { focusedField = nil }
        .animation(Motion.quick, value: model.emailError ?? model.passwordError ?? model.errorMessage)
        .onboardingChrome()
        .bottomActions {
            PrimaryButton(title: "Create account", isLoading: model.isSaving) {
                focusedField = nil
                Task { await model.signUp() }
            }
            .disabled(!model.canSignUp)
            .animation(Motion.quick, value: model.canSignUp)
        }
        .navigationDestination(isPresented: $isPickingCountry) {
            CountryPickerScreen(selection: $model.country)
        }
        .sheet(isPresented: $isShowingRules) {
            CommunityRulesSheet { model.hasAgreedToRules = true }
        }
        .onAppear {
            guard !hasAutoFocused else { return }
            hasAutoFocused = true
            if model.email.isEmpty { focusedField = .email }
        }
    }

    /// Focused row lifts slightly (surface + 2 % brightness, `motion.quick`).
    private func rowBackground(for field: Field) -> some View {
        Palette.surface
            .brightness(focusedField == field ? 0.02 : 0)
            .animation(Motion.quick, value: focusedField)
    }
}
