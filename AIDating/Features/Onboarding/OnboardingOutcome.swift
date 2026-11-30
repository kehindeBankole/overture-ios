enum OnboardingOutcome: Equatable {
    case inProgress
    /// The server returned UNDER_18 (403). The account is blocked.
    case blockedUnderAge
    /// Setup is done (`onboardingStep` = done): the main tab bar.
    case finished
}
