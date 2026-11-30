import Foundation
import Testing
@testable import AIDating

struct OnboardingModelTests {
    nonisolated private static let today = BirthDate.date(from: "2026-11-27")!

    private func makeModel(
        _ profile: Profile = .empty,
        session: AuthSession? = nil
    ) -> (OnboardingModel, MockProfileService, MockAuthService) {
        let service = MockProfileService(profile: profile, now: { Self.today })
        let auth = MockAuthService(session: session, now: { Self.today })
        return (OnboardingModel.test(service: service, auth: auth, now: { Self.today }), service, auth)
    }

    /// Fills every field before and including sign-up with valid values.
    private func fillSignUp(_ model: OnboardingModel, email: String = "ada@example.com") {
        model.firstName = "  Ada "
        model.dateOfBirth = BirthDate.date(from: "1998-03-12")!
        model.country = "NG"
        model.email = email
        model.newPassword = "longenough"
        model.hasAgreedToRules = true
    }

    // MARK: Name and birth date (local only)

    @Test func nameAndBirthDateAreLocalUntilSignUp() async {
        let (model, service, auth) = makeModel()
        model.firstName = "Ada"
        model.submitName()
        model.dateOfBirth = BirthDate.date(from: "1998-03-12")!
        model.confirmDateOfBirth()
        #expect(model.path == [.dateOfBirth, .signUp])
        #expect(await service.receivedPatches.isEmpty)
        #expect(await auth.receivedSignUps.isEmpty)
    }

    @Test func blankNameIsInvalid() {
        let (model, _, _) = makeModel()
        model.firstName = "   "
        #expect(!model.isNameValid)
        model.submitName()
        #expect(model.path.isEmpty)
    }

    @Test func underEighteenIsBlockedBeforeAnythingIsSent() async {
        let (model, _, auth) = makeModel()
        model.dateOfBirth = BirthDate.date(from: "2010-01-01")!
        model.confirmDateOfBirth()
        #expect(model.outcome == .blockedUnderAge)
        #expect(await auth.receivedSignUps.isEmpty)
    }

    // MARK: Sign up

    @Test func signUpSendsEverythingOnceAndReplacesTheStack() async {
        let (model, _, auth) = makeModel()
        fillSignUp(model)
        model.path = [.firstName, .dateOfBirth, .signUp]
        #expect(model.canSignUp)
        await model.signUp()
        #expect(await auth.receivedSignUps == [SignUpRequest(
            email: "ada@example.com", password: "longenough", displayName: "Ada",
            dateOfBirth: "1998-03-12", country: "NG", rulesVersion: CommunityRules.version
        )])
        #expect(model.path == [.gender])
    }

    @Test func signUpNeedsRulesCountryEmailAndPassword() {
        let (model, _, _) = makeModel()
        fillSignUp(model)
        #expect(model.canSignUp)
        model.hasAgreedToRules = false
        #expect(!model.canSignUp)
        model.hasAgreedToRules = true
        model.country = nil
        #expect(!model.canSignUp)
        model.country = "NG"
        model.newPassword = "short"
        #expect(!model.canSignUp)
    }

    @Test func takenEmailOffersLogInInsteadWithEmailKept() async {
        let (model, _, _) = makeModel()
        fillSignUp(model, email: MockAuthService.existingEmail)
        model.path = [.firstName, .dateOfBirth, .signUp]
        await model.signUp()
        #expect(model.isEmailTaken)
        #expect(model.emailError == "An account with this email already exists.")
        model.logInInstead()
        #expect(model.path.isEmpty)
        #expect(model.email == MockAuthService.existingEmail)
    }

    @Test func serverUnderAgeBlocks() async {
        let failing = FailingAuthService(error: APIError(statusCode: 403, code: .underAge))
        let model = OnboardingModel.test(service: MockProfileService(), auth: failing, now: { Self.today })
        fillSignUp(model)
        await model.signUp()
        #expect(model.outcome == .blockedUnderAge)
    }

    @Test func validationErrorsLandUnderTheirFields() async {
        let error = APIError(statusCode: 400, code: .validationFailed, message: "Validation failed",
                             fields: [APIFieldError(path: "country", message: "Choose a valid country.")])
        let model = OnboardingModel.test(service: MockProfileService(), auth: FailingAuthService(error: error), now: { Self.today })
        fillSignUp(model)
        await model.signUp()
        #expect(model.countryError == "Choose a valid country.")
        #expect(model.errorCount == 1)
    }

    // MARK: Log in and resume

    @Test func returningUserLogsInAndResumes() async {
        var profile = Profile.empty
        profile.gender = .woman
        let (model, _, _) = makeModel(profile)
        model.email = MockAuthService.existingEmail
        model.password = MockAuthService.existingPassword
        await model.logIn()
        #expect(model.path == [.gender, .interestedIn])
    }

    @Test func wrongPasswordShowsInlineError() async {
        let (model, _, _) = makeModel()
        model.email = MockAuthService.existingEmail
        model.password = "wrong"
        await model.logIn()
        #expect(model.passwordError == "Email or password is incorrect.")
        #expect(model.path.isEmpty)
    }

    @Test func launchWithStoredSessionStartsAtWelcomeLoggedOut() async {
        let (model, _, auth) = makeModel(session: AuthSession(email: "a@b.co"))
        await model.load()
        #expect(model.path.isEmpty)
        #expect(model.outcome == .inProgress)
        #expect(model.session == nil)
        #expect(await auth.currentSession() == nil)
    }

    @Test func loginResumesWhereOnboardingStepSays() async {
        let cases: [(OnboardingProgress, [OnboardingStep]?)] = [
            (.gender, [.gender]),
            (.interestedIn, [.gender, .interestedIn]),
            (.photo, [.addPhoto]),
            (.datingMode, [.gender, .interestedIn, .addPhoto, .howYouDate]),
            (.done, nil),
        ]
        for (step, expected) in cases {
            let me = StubMeService(step: step)
            let model = OnboardingModel.test(
                service: MockProfileService(), auth: MockAuthService(), me: me, now: { Self.today }
            )
            model.email = MockAuthService.existingEmail
            model.password = MockAuthService.existingPassword
            await model.logIn()
            if let expected {
                #expect(model.path == expected)
            } else {
                #expect(model.outcome == .finished)
            }
        }
    }

    @Test func mockDerivesStepWithServerRule() {
        var profile = Profile.empty
        var settings = DatingSettings.empty
        #expect(OnboardingProgress.derive(profile: profile, settings: settings) == .gender)
        profile.gender = .woman
        #expect(OnboardingProgress.derive(profile: profile, settings: settings) == .interestedIn)
        profile.interestedIn = [.man]
        #expect(OnboardingProgress.derive(profile: profile, settings: settings) == .datingMode)
        settings.mode = .manual
        #expect(OnboardingProgress.derive(profile: profile, settings: settings) == .done)
    }

    @Test func noSessionStartsAtWelcome() async {
        let (model, _, _) = makeModel()
        await model.load()
        #expect(model.path.isEmpty)
        #expect(model.outcome == .inProgress)
    }

    // MARK: Gender and interested in

    @Test func genderSendsOnlyChangedFields() async {
        let (model, service, _) = makeModel()
        model.gender = .woman
        await model.submitGender()
        #expect(await service.receivedPatches == [ProfilePatch(gender: .woman)])
        // Routed from the response's onboardingStep (interested_in), not a hardcoded "next".
        #expect(model.path == [.gender, .interestedIn])
    }

    @Test func interestedInIsSentInStableOrder() async {
        var profile = Profile.empty
        profile.gender = .woman // gender is set, so the server's next step after interests is dating_mode
        let (model, service, _) = makeModel(profile)
        model.toggleInterest(.nonBinary)
        model.toggleInterest(.woman)
        await model.submitInterestedIn()
        #expect(await service.receivedPatches == [ProfilePatch(interestedIn: [.woman, .nonBinary])])
        #expect(model.path == [.gender, .interestedIn, .addPhoto, .howYouDate])
    }

    @Test func routingFollowsTheServerNotAFixedOrder() async {
        // Gender saved, but the server says interests are still missing → it decides, not the app.
        let (model, _, _) = makeModel()
        model.toggleInterest(.man)
        await model.submitInterestedIn()
        #expect(model.path == [.gender])
    }

    @Test func profileValidationErrorShowsServerText() async {
        let error = APIError(statusCode: 400, code: .validationFailed, message: "Validation failed",
                             fields: [APIFieldError(path: "gender", message: "Choose one of the options.")])
        let model = OnboardingModel.test(service: FailingProfileService(error: error), now: { Self.today })
        model.gender = .woman
        await model.submitGender()
        #expect(model.errorMessage == "Choose one of the options.")
        #expect(model.path.isEmpty)
    }

    // MARK: Forgot password

    @Test func forgotPasswordFlowLogsInAndResumes() async {
        let (model, _, _) = makeModel()
        model.email = "ada@example.com"
        model.path = [.forgotPassword]
        await model.sendResetCode()
        #expect(model.path == [.forgotPassword, .resetCode])
        #expect(model.resendAvailableAt > Self.today)
        model.resetCode = MockAuthService.resetCode
        await model.verifyResetCode()
        #expect(model.path.last == .newPassword)
        model.resetNewPassword = "newpassword1"
        model.resetConfirmPassword = "newpassword2"
        #expect(!model.canSaveNewPassword)
        model.resetConfirmPassword = "newpassword1"
        await model.saveNewPassword()
        #expect(model.path == [.gender])
    }

    @Test func wrongResetCodeClearsBoxesAndShowsError() async {
        let (model, _, _) = makeModel()
        model.email = "ada@example.com"
        model.resetCode = "000000"
        await model.verifyResetCode()
        #expect(model.resetCode.isEmpty)
        #expect(model.errorMessage == "That code is incorrect or has expired.")
    }

    @Test func fiveWrongCodesLockUntilANewCodeIsSent() async {
        let (model, _, _) = makeModel()
        model.email = "ada@example.com"
        for _ in 0..<OnboardingModel.maxCodeAttempts {
            model.resetCode = "000000"
            await model.verifyResetCode()
        }
        #expect(model.isResetCodeLocked)
        model.resetCode = MockAuthService.resetCode
        await model.verifyResetCode()
        #expect(model.path.isEmpty) // locked: nothing sent
        await model.resendResetCode()
        #expect(!model.isResetCodeLocked)
    }

    @Test func resetExpiresTenMinutesAfterVerifyingAndReturnsToEmailStep() async {
        let clock = TestClock(Self.today)
        let auth = MockAuthService(now: { Self.today })
        let model = OnboardingModel.test(service: MockProfileService(), auth: auth, now: { clock.now })
        model.email = "ada@example.com"
        model.path = [.forgotPassword, .resetCode]
        model.resetCode = MockAuthService.resetCode
        await model.verifyResetCode()
        #expect(model.path.last == .newPassword)

        clock.now = Self.today.addingTimeInterval(OnboardingModel.resetTokenLifetime + 1)
        model.resetNewPassword = "newpassword1"
        model.resetConfirmPassword = "newpassword1"
        await model.saveNewPassword()
        #expect(model.isShowingResetExpired)
        #expect(model.session == nil)

        model.acknowledgeResetExpired()
        #expect(model.path == [.forgotPassword])
        #expect(model.email == "ada@example.com")
    }

    @Test(arguments: [("ada@example.com", "short", false), ("not-an-email", "longenough", false), ("a@b", "longenough", false), ("a@b.co", "longenough", true)])
    func emailAndPasswordValidation(email: String, password: String, expected: Bool) {
        #expect((SignUpValidation.isValidEmail(email) && SignUpValidation.isValidPassword(password)) == expected)
    }
}

struct DatingModeStepTests {
    private func makeModel() -> (OnboardingModel, MockDatingSettingsService) {
        let settings = MockDatingSettingsService()
        return (OnboardingModel.test(service: MockProfileService(), datingSettings: settings), settings)
    }

    @Test func discoveryIsPreselectedAndFinishes() async {
        let (model, settings) = makeModel()
        #expect(model.datingMode == .discovery)
        await model.submitDatingMode()
        #expect(await settings.receivedPatches == [DatingSettingsPatch(mode: .discovery)])
        #expect(model.outcome == .finished)
    }

    @Test func manualSendsModeAloneSoConsentIsKept() async {
        let (model, settings) = makeModel()
        model.datingMode = .manual
        await model.submitDatingMode()
        #expect(await settings.receivedPatches == [DatingSettingsPatch(mode: .manual)])
    }

    @Test func agentGoesToConsentWithoutSaving() async {
        let (model, settings) = makeModel()
        model.datingMode = .agent
        await model.submitDatingMode()
        #expect(model.path == [.meetAgent])
        #expect(await settings.receivedPatches.isEmpty)
    }

    @Test func turningOnAgentRecordsConsentThenBoundaries() async {
        let (model, settings) = makeModel()
        await model.turnOnAgent()
        #expect(await settings.receivedPatches == [DatingSettingsPatch(mode: .agent, agentOptIn: true, agentConsentVersion: AgentConsent.version)])
        #expect(model.path == [.agentBoundaries])
    }

    @Test func notNowFallsBackToDiscovery() async {
        let (model, settings) = makeModel()
        model.datingMode = .agent
        await model.declineAgent()
        #expect(await settings.receivedPatches == [DatingSettingsPatch(mode: .discovery, agentOptIn: false)])
        #expect(model.datingMode == .discovery)
        #expect(model.outcome == .finished)
    }

    @Test func agentModeWithoutConsentIsRejected() async throws {
        let settings = MockDatingSettingsService()
        await #expect(throws: APIError.self) {
            _ = try await settings.update(DatingSettingsPatch(mode: .agent))
        }
        let saved = try await settings.update(DatingSettingsPatch(mode: .agent, agentOptIn: true))
        #expect(saved.mode == .agent)
        await #expect(throws: APIError.self) {
            _ = try await settings.update(DatingSettingsPatch(agentOptIn: false))
        }
    }

    @Test func boundariesSendOnlyEnabledTopicsInStableOrder() async {
        let (model, settings) = makeModel()
        model.sharedTopics[.faith] = true
        model.sharedTopics[.job] = true
        model.sharedTopics[.neighbourhood] = false
        await model.submitBoundaries()
        #expect(await settings.receivedPatches == [DatingSettingsPatch(sharedTopics: [.job, .faith])])
        #expect(model.outcome == .finished)
    }
}

/// Returns a fixed `GET /me` with the given step.
private struct StubMeService: MeService {
    let step: OnboardingProgress
    func fetchMe() async throws -> MeResponse {
        MeResponse(user: .init(id: "u1", email: "a@b.co"), profile: .empty, datingSettings: .empty, onboardingStep: step)
    }
}

/// Settable time source for tests.
private final class TestClock {
    var now: Date
    init(_ now: Date) { self.now = now }
}

/// Always throws the given error on update.
private struct FailingProfileService: ProfileService {
    let error: APIError
    func fetchMyProfile() async throws -> Profile { .empty }
    func updateMyProfile(_ patch: ProfilePatch) async throws -> MeResponse { throw error }
    func updateDetail(_ patch: DetailPatch) async throws -> MeResponse { throw error }
}

/// Throws the given error from every account call.
private struct FailingAuthService: AuthService {
    let error: APIError
    func currentSession() async -> AuthSession? { nil }
    func logIn(email: String, password: String) async throws -> AuthResult { throw error }
    func signUp(_ request: SignUpRequest) async throws -> AuthResult { throw error }
    func continueWithApple(identityToken: String) async throws -> AuthResult { throw error }
    func continueWithGoogle(idToken: String) async throws -> AuthResult { throw error }
    func requestPasswordReset(email: String) async throws { throw error }
    func verifyResetCode(email: String, code: String) async throws -> String { throw error }
    func resetPassword(email: String, token: String, newPassword: String, confirmPassword: String) async throws -> AuthResult { throw error }
    func signOut() async {}
}
