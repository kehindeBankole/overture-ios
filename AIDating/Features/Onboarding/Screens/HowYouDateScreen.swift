import SwiftUI

/// Discovery is pre-selected. Agent continues to Meet Your Agent;
/// Discovery and Manual finish onboarding.
struct HowYouDateScreen: View {
    var context: EditingContext = .onboarding
    @Environment(OnboardingModel.self) private var model

    var body: some View {
        Form {
            Section {
                ForEach(DatingMode.allCases, id: \.self) { mode in
                    OptionRow(
                        systemImage: mode.systemImage,
                        title: mode.title,
                        detail: mode.detail,
                        isSelected: model.datingMode == mode
                    ) {
                        model.datingMode = mode
                    }
                    .listRowBackground(Palette.surface)
                }
            } header: {
                OnboardingSectionHeader(title: "How do you want to date?", subtitle: "You can change this anytime.")
            } footer: {
                VStack(alignment: .leading, spacing: Metrics.space8) {
                    ErrorFooter(message: model.errorMessage)
                    Text("Your profile, matches and chats stay the same whichever you pick.")
                }
            }
        }
        .groupedFormStyle()
        .onboardingChrome()
        .bottomActions {
            PrimaryButton(title: context.primaryTitle, isLoading: model.isSaving) {
                Task { await model.submitDatingMode() }
            }
        }
    }
}
