import Foundation
@testable import AIDating

extension OnboardingModel {
    /// An `OnboardingModel` wired to the in-memory test doubles. Pass any double to override it.
    static func test(
        service: any ProfileService = MockProfileService(),
        auth: any AuthService = MockAuthService(),
        datingSettings: any DatingSettingsService = MockDatingSettingsService(),
        me: (any MeService)? = nil,
        photos: any PhotosService = MockPhotosService(),
        now: @escaping () -> Date = { .now },
        calendar: Calendar = .current
    ) -> OnboardingModel {
        OnboardingModel(
            service: service,
            auth: auth,
            datingSettings: datingSettings,
            me: me ?? MockMeService(profile: service, settings: datingSettings),
            photos: photos,
            now: now,
            calendar: calendar
        )
    }
}
