/// Pushed onboarding destinations. Welcome is the stack root until sign-up;
/// after sign-up the stack is replaced and Gender becomes the root.
enum OnboardingStep: Hashable {
    // Before the account exists (nothing is sent until .signUp)
    case firstName
    case dateOfBirth
    case signUp
    // Forgot password, pushed from Welcome
    case forgotPassword
    case resetCode
    case newPassword
    // After sign-up
    case gender
    case interestedIn
    case addPhoto
    case howYouDate
    case meetAgent
    case agentBoundaries
}

