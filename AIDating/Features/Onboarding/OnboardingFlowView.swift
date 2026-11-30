import SwiftUI

/// NavigationStack for onboarding, rooted at Welcome.
struct OnboardingFlowView: View {
    /// Plays the wordmark handoff on Welcome. True once per cold launch.
    let playIntro: Bool
    @Environment(OnboardingModel.self) private var model

    var body: some View {
        @Bindable var model = model
        NavigationStack(path: $model.path) {
            WelcomeScreen(playIntro: playIntro)
                // The navigation container's own background (system white/black by default)
                // shows behind the keyboard's rounded corners. Paint it with the app color.
                .containerBackground(Palette.background, for: .navigation)
                .navigationDestination(for: OnboardingStep.self) { step in
                    destination(for: step)
                        .containerBackground(Palette.background, for: .navigation)
                }
        }
        .onChange(of: model.path) {
            model.clearError()
        }
    }

    @ViewBuilder
    private func destination(for step: OnboardingStep) -> some View {
        switch step {
        case .firstName: FirstNameScreen()
        case .dateOfBirth: DateOfBirthScreen()
        case .signUp: SignUpScreen()
        case .forgotPassword: ForgotPasswordScreen()
        case .resetCode: ResetCodeScreen()
        case .newPassword: NewPasswordScreen()
        case .gender: GenderScreen(showsBackButton: false)
        case .interestedIn: InterestedInScreen()
        case .addPhoto: AddPhotoScreen()
        case .howYouDate: HowYouDateScreen()
        case .meetAgent: MeetAgentScreen()
        case .agentBoundaries: AgentBoundariesScreen()
        }
    }
}
