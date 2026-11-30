/// `onboardingStep` from `GET /me`: where to resume. The server derives it from the data,
/// so edits made in Settings keep it accurate. No step for Meet Your Agent (consent is saved with Agent
/// mode, so a gap leaves mode null → `datingMode`) or Boundaries (optional).
nonisolated enum OnboardingProgress: String, Decodable, Sendable {
    case gender
    case interestedIn = "interested_in"
    /// At least one photo. Accounts made before photos land here too.
    case photo
    case datingMode = "dating_mode"
    case done

    /// Steps to push for this progress; nil means onboarding is done (Home).
    var path: [OnboardingStep]? {
        switch self {
        case .gender: [.gender]
        case .interestedIn: [.gender, .interestedIn]
        // Resuming at the photo step opens it alone, with no back button.
        case .photo: [.addPhoto]
        case .datingMode: [.gender, .interestedIn, .addPhoto, .howYouDate]
        case .done: nil
        }
    }
}
