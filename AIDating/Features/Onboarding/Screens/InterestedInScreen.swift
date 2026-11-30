import SwiftUI

/// Multi-selection, 1–3 values.
struct InterestedInScreen: View {
    var context: EditingContext = .onboarding
    @Environment(OnboardingModel.self) private var model

    var body: some View {
        Form {
            Section {
                ForEach(Gender.allCases, id: \.self) { option in
                    SelectableRow(title: option.interestLabel, isSelected: model.interestedIn.contains(option)) {
                        model.toggleInterest(option)
                    }
                    .listRowBackground(Palette.surface)
                }
            } header: {
                OnboardingSectionHeader(title: "Who would you like to meet?", subtitle: "This decides who you see in Discovery.")
            } footer: {
                VStack(alignment: .leading, spacing: Metrics.space8) {
                    ErrorFooter(message: model.errorMessage)
                    Text("Choose all that apply.")
                    Text("Only used for matching. Never shown on your profile. Change it anytime in Settings.")
                }
            }
            .shakeOnError(trigger: model.errorCount)
        }
        .groupedFormStyle()
        .animation(Motion.quick, value: model.errorMessage)
        .onboardingChrome()
        .bottomActions {
            PrimaryButton(title: context.primaryTitle, isLoading: model.isSaving) {
                Task { await model.submitInterestedIn() }
            }
            .disabled(!model.canSubmitInterestedIn)
        }
    }
}
