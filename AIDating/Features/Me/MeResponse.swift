/// `GET /me`: everything the app needs on launch in one call.
nonisolated struct MeResponse: Decodable, Sendable {
    nonisolated struct User: Decodable, Sendable {
        let id: String
        let email: String

        init(id: String, email: String) {
            self.id = id
            self.email = email
        }
    }

    let user: User
    let profile: Profile
    let datingSettings: DatingSettings
    let onboardingStep: OnboardingProgress
    /// My photos in order (0 = main). Signed links: don't store them.
    let photos: [Photo]
    /// Me, exactly as others see me in Discover. Null before gender is set.
    let card: PersonCard?

    init(
        user: User,
        profile: Profile,
        datingSettings: DatingSettings,
        onboardingStep: OnboardingProgress,
        photos: [Photo] = [],
        card: PersonCard? = nil
    ) {
        self.user = user
        self.profile = profile
        self.datingSettings = datingSettings
        self.onboardingStep = onboardingStep
        self.photos = photos
        self.card = card
    }

    private enum CodingKeys: String, CodingKey {
        case user, profile, datingSettings, onboardingStep, photos, card
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        user = try container.decode(User.self, forKey: .user)
        profile = try container.decode(Profile.self, forKey: .profile)
        datingSettings = try container.decode(DatingSettings.self, forKey: .datingSettings)
        onboardingStep = try container.decode(OnboardingProgress.self, forKey: .onboardingStep)
        photos = try container.decodeIfPresent([Photo].self, forKey: .photos) ?? []
        card = try container.decodeIfPresent(PersonCard.self, forKey: .card)
    }
}
