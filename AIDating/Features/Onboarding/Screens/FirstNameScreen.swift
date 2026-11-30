import SwiftUI

struct FirstNameScreen: View {
    @Environment(OnboardingModel.self) private var model
    @FocusState private var isNameFocused: Bool
    /// Auto-focus only on first appearance, not every time the user comes back.
    @State private var hasAutoFocused = false

    var body: some View {
        @Bindable var model = model
        Form {
            Section {
                TextFieldRow(placeholder: "First name", text: $model.firstName)
                    .textContentType(.givenName)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .submitLabel(.continue)
                    .focused($isNameFocused)
                    .onSubmit(submit)
                    .listRowBackground(Palette.surface)
                    .shakeOnError(trigger: model.errorCount)
            } header: {
                OnboardingSectionHeader(
                    title: "What's your first name?",
                    subtitle: "This is how you will appear to people you meet."
                )
            } footer: {
                VStack(alignment: .leading, spacing: Metrics.space8) {
                    ErrorFooter(message: model.errorMessage)
                    Text("Use the name you go by. You can change it later in Profile.")
                }
                .animation(Motion.quick, value: model.errorMessage)
            }
        }
        .groupedFormStyle()
        .dismissesKeyboard { isNameFocused = false }
        .onboardingChrome()
        .bottomActions {
            PrimaryButton(title: "Continue", action: submit)
                .disabled(!model.isNameValid)
                .animation(Motion.quick, value: model.isNameValid)
        }
        .onAppear {
            guard !hasAutoFocused else { return }
            hasAutoFocused = true
            isNameFocused = true
        }
    }

    private func submit() {
        // Release focus before pushing. Otherwise SwiftUI restores it when the user swipes
        // back, the keyboard rises mid-transition, and it covers the pinned Continue button.
        isNameFocused = false
        model.submitName()
    }
}
