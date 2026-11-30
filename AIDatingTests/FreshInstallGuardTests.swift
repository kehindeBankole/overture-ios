import Foundation
import Testing
@testable import AIDating

struct FreshInstallGuardTests {
    private func freshDefaults() -> UserDefaults {
        let name = "test.freshinstall.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    private let leftover = AuthTokens(accessToken: "a", refreshToken: "r", expiresAt: .now.addingTimeInterval(900))

    @Test func freshInstallClearsLeftoverKeychainLogin() {
        let tokens = InMemoryTokenStore(leftover)
        #expect(FreshInstallGuard.run(defaults: freshDefaults(), tokens: tokens))
        #expect(tokens.load() == nil)
    }

    @Test func laterLaunchesKeepTheLogin() {
        let defaults = freshDefaults()
        FreshInstallGuard.run(defaults: defaults, tokens: InMemoryTokenStore())
        let tokens = InMemoryTokenStore(leftover)
        #expect(!FreshInstallGuard.run(defaults: defaults, tokens: tokens))
        #expect(tokens.load() == leftover)
    }

    @Test func logOutFromFinishedReturnsToWelcome() async {
        let model = OnboardingModel.test(service: MockProfileService(), auth: MockAuthService())
        model.email = MockAuthService.existingEmail
        model.password = MockAuthService.existingPassword
        await model.logIn()
        await model.logOutToWelcome()
        #expect(model.session == nil)
        #expect(model.path.isEmpty)
        #expect(model.outcome == .inProgress)
    }
}

