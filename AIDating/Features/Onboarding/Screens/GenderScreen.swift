import SwiftUI

/// Single selection plus "Show on profile".
struct GenderScreen: View {
    var context: EditingContext = .onboarding
    var showsBackButton = true
    @Environment(OnboardingModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Form {
            Section {
                ForEach(Gender.allCases, id: \.self) { option in
                    SelectableRow(title: option.identityLabel, isSelected: model.gender == option) {
                        model.gender = option
                    }
                    .listRowBackground(Palette.surface)
                }
            } header: {
                OnboardingSectionHeader(title: "How do you identify?", subtitle: "Pick the one that fits best.")
            } footer: {
                ErrorFooter(message: model.errorMessage)
            }
            .shakeOnError(trigger: model.errorCount)

            Section {
                ToggleRow(title: "Show on profile", isOn: $model.showGenderOnProfile)
                    .listRowBackground(Palette.surface)
            } footer: {
                Text("When off, your gender is still used for matching but is not shown on your profile.")
            }
        }
        .groupedFormStyle()
        .animation(Motion.quick, value: model.errorMessage)
        .onboardingChrome(showsBackButton: showsBackButton)
        .bottomActions {
            PrimaryButton(title: context.primaryTitle, isLoading: model.isSaving) {
                Task { await model.submitGender() }
            }
            .disabled(!model.canSubmitGender)
        }
    }
}
