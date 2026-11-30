@testable import AIDating

nonisolated extension OnboardingProgress {
    /// The server's rule for `onboardingStep`, so the test doubles can answer `GET /me`.
    static func derive(profile: Profile, settings: DatingSettings) -> OnboardingProgress {
        if profile.gender == nil { return .gender }
        if profile.interestedIn.isEmpty { return .interestedIn }
        if settings.mode == nil { return .datingMode }
        return .done
    }
}
