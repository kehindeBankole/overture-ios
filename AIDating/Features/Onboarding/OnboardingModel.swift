import Foundation
import Observation

/// Drives onboarding from Welcome to Home:
/// Welcome → First name → Date of birth → Sign up (account created here, once)
/// → Gender → Interested in → Add photo → How you date → [Meet your agent → Boundaries].
/// Nothing is sent before Sign up: name and date of birth are held in memory only.
@Observable
final class OnboardingModel {
    var path: [OnboardingStep] = []
    private(set) var outcome: OnboardingOutcome = .inProgress
    private(set) var session: AuthSession?

    // Log in / Sign up. The email is shared so "Log in instead" can carry it back.
    var email = ""
    var password = ""
    var newPassword = ""
    /// ISO code. Pre-filled from the phone's region when the server accepts it.
    var country: String? = CountryCatalog.defaultCode()
    var hasAgreedToRules = false
    /// Sign up got EMAIL_TAKEN: show the "Log in instead" action.
    private(set) var isEmailTaken = false

    // Forgot password
    var resetCode = ""
    var resetNewPassword = ""
    var resetConfirmPassword = ""
    /// Wrong codes since the last send. After 5 the server kills the code.
    private(set) var wrongCodeAttempts = 0
    static let maxCodeAttempts = 5
    /// When the reset token was issued; the server expires it 10 minutes later.
    private(set) var resetTokenIssuedAt: Date?
    static let resetTokenLifetime: TimeInterval = 10 * 60
    /// "This reset has expired." alert. OK goes back to the email step.
    var isShowingResetExpired = false
    /// When "Resend code" unlocks (60 s after each send).
    private(set) var resendAvailableAt: Date = .distantPast
    private(set) var resetToken: String?
    static let resendDelay: TimeInterval = 60
    static let resetCodeLength = 6

    // Profile
    var firstName = ""
    var dateOfBirth: Date
    var gender: Gender?
    var showGenderOnProfile = true
    var interestedIn: Set<Gender> = []

    // Dating settings
    var datingMode: DatingMode = .discovery
    /// Topics the agent may discuss. All off by default.
    var sharedTopics = AgentTopicSelection()
    private(set) var savedSettings: DatingSettings = .empty

    private(set) var saved: Profile = .empty
    private(set) var isSaving = false
    /// The one photo slot on Add Photo.
    private(set) var photoSlot: PhotoSlotState = .empty
    /// The prepared photo, kept for Try again after a network failure.
    private var pendingPhoto: LocalPhoto?
    private(set) var errorMessage: String?
    /// Shown on Welcome after the session ends (refresh failed).
    private(set) var sessionNotice: String?
    private(set) var emailError: String?
    private(set) var passwordError: String?
    /// Server error for the Confirm password field.
    private(set) var confirmPasswordError: String?
    private(set) var countryError: String?
    /// Increments on every failure; drives the shake and `.error` haptic.
    private(set) var errorCount = 0

    private let service: any ProfileService
    private let me: any MeService
    private let auth: any AuthService
    private let datingSettings: any DatingSettingsService
    private let photos: any PhotosService
    private let now: () -> Date
    private let calendar: Calendar

    init(
        service: any ProfileService,
        auth: any AuthService,
        datingSettings: any DatingSettingsService,
        me: any MeService,
        photos: any PhotosService,
        now: @escaping () -> Date = { .now },
        calendar: Calendar = .current
    ) {
        self.service = service
        self.auth = auth
        self.datingSettings = datingSettings
        self.me = me
        self.photos = photos
        self.now = now
        self.calendar = calendar
        // Wheel starts 25 years back so most people scroll a little, not decades.
        dateOfBirth = calendar.date(byAdding: .year, value: -25, to: now()) ?? now()
    }

    // MARK: Derived state

    var trimmedEmail: String { email.trimmingCharacters(in: .whitespacesAndNewlines) }
    var trimmedName: String { firstName.trimmingCharacters(in: .whitespacesAndNewlines) }
    var isNameValid: Bool { (1...50).contains(trimmedName.count) }
    var age: Int { BirthDate.age(of: dateOfBirth, on: now(), calendar: calendar) }
    var latestAllowedBirthDate: Date { now() }
    var canLogIn: Bool { SignUpValidation.isValidEmail(email) && !password.isEmpty }
    var canSignUp: Bool {
        country != nil && SignUpValidation.isValidEmail(email)
            && SignUpValidation.isValidPassword(newPassword) && hasAgreedToRules
    }
    var canSendResetCode: Bool { SignUpValidation.isValidEmail(email) }
    var isResetCodeComplete: Bool { resetCode.count == Self.resetCodeLength }
    var canSaveNewPassword: Bool {
        SignUpValidation.isValidPassword(resetNewPassword) && resetConfirmPassword == resetNewPassword
    }
    /// True after 5 wrong codes: the code is dead, a new one is needed.
    var isResetCodeLocked: Bool { wrongCodeAttempts >= Self.maxCodeAttempts }
    var passwordsMismatch: Bool { !resetConfirmPassword.isEmpty && resetConfirmPassword != resetNewPassword }
    var canSubmitGender: Bool { gender != nil }
    var canSubmitInterestedIn: Bool { !interestedIn.isEmpty }

    // MARK: Loading

    /// Restores the session and resumes where `GET /me` says.
    /// Every launch starts at Welcome: a session left from the last run is dropped, so
    /// closing the app logs you out. `GET /me` routing runs after login (`authenticate`).
    func load() async {
        if await auth.currentSession() != nil {
            await auth.signOut()
        }
        session = nil
        path = []
    }

    /// `GET /me` → apply profile and settings, then route by `onboardingStep`.
    private func syncWithServer() async throws {
        let response = try await me.fetchMe()
        applyPhotos(response.photos)
        apply(response.profile)
        apply(response.datingSettings)
        follow(response.onboardingStep)
    }

    /// The server owns the order of setup steps; the app only maps a step to its screen.
    private func follow(_ step: OnboardingProgress) {
        if let path = step.path {
            self.path = path
        } else {
            outcome = .finished
        }
    }

    // MARK: Log in, Apple, Google

    func logIn() async {
        guard canLogIn else { return }
        await authenticate { [auth, trimmedEmail, password] in
            try await auth.logIn(email: trimmedEmail, password: password)
        }
    }

    /// Called with the identity token from SignInWithAppleButton.
    func continueWithApple(identityToken: String) async {
        await authenticate { [auth] in try await auth.continueWithApple(identityToken: identityToken) }
    }

    /// TODO(google): run the Google Sign-In flow, then pass its ID token to `auth.continueWithGoogle`.
    func continueWithGoogle() async {
        fail("Google sign-in isn't available yet.")
    }

    /// Sign in with Apple failed before we got a token (not a cancel).
    func appleSignInFailed() {
        fail("Couldn't sign in with Apple. Try again.")
    }

    // MARK: Name and date of birth (local only)

    func submitName() {
        guard isNameValid else { return }
        path.append(.dateOfBirth)
    }

    /// "Yes, that's right" on the date-of-birth sheet. Under 18 ends here: nothing is sent, nothing is stored.
    func confirmDateOfBirth() {
        guard age >= BirthDate.minimumAge else {
            outcome = .blockedUnderAge
            return
        }
        path.append(.signUp)
    }

    // MARK: Sign up

    func signUp() async {
        guard canSignUp, let country, age >= BirthDate.minimumAge else { return }
        let request = SignUpRequest(
            email: trimmedEmail,
            password: newPassword,
            displayName: trimmedName,
            dateOfBirth: BirthDate.string(from: dateOfBirth),
            country: country,
            rulesVersion: CommunityRules.version
        )
        clearError()
        isSaving = true
        defer { isSaving = false }
        do {
            session = try await auth.signUp(request).session
            // Replace the stack: Gender is the new root, so back can't return into sign-up.
            // GET /me also sets `saved`, so later PATCHes send only real changes.
            if (try? await syncWithServer()) == nil { path = [.gender] }
        } catch let error as APIError {
            switch error.code {
            case .underAge:
                outcome = .blockedUnderAge
                return
            case .tooManyRequests:
                errorMessage = error.rateLimitMessage
            case .emailTaken:
                isEmailTaken = true
                emailError = "An account with this email already exists."
            case .weakPassword:
                passwordError = "Use at least 8 characters."
            case .validationFailed:
                // Server text is user-facing: show it under the field it names.
                emailError = error.messages(for: "email").first
                passwordError = error.messages(for: "password").first
                countryError = error.messages(for: "country").first
                let other = ["displayName", "dateOfBirth", "rulesVersion"].lazy.compactMap { error.messages(for: $0).first }.first
                if emailError == nil, passwordError == nil, countryError == nil {
                    errorMessage = other ?? "Check your details and try again."
                }
            default:
                errorMessage = "Something went wrong. Try again."
            }
            errorCount += 1
        } catch {
            fail("Couldn't connect. Check your connection and try again.")
        }
    }

    /// EMAIL_TAKEN → "Log in instead": back to Welcome with the email filled in.
    func logInInstead() {
        password = ""
        path = []
    }

    // MARK: Forgot password

    /// "Send code". Same result whether or not the account exists.
    func sendResetCode() async {
        guard canSendResetCode else { return }
        guard await requestResetCode() else { return }
        resetCode = ""
        path.append(.resetCode)
    }

    /// "Resend code": restarts the 60 s countdown.
    func resendResetCode() async {
        if await requestResetCode() { resetCode = "" }
    }

    /// Expired-reset alert OK: back to the email step with the email kept.
    func acknowledgeResetExpired() {
        resetToken = nil
        resetTokenIssuedAt = nil
        isShowingResetExpired = false
        path = [.forgotPassword]
    }

    /// Runs when the 6th digit lands, or from "Continue".
    func verifyResetCode() async {
        guard isResetCodeComplete, !isResetCodeLocked else { return }
        clearError()
        isSaving = true
        defer { isSaving = false }
        do {
            resetToken = try await auth.verifyResetCode(email: trimmedEmail, code: resetCode)
            resetTokenIssuedAt = now()
            resetNewPassword = ""
            resetConfirmPassword = ""
            path.append(.newPassword)
        } catch let error as APIError where error.code == .tooManyRequests {
            fail(error.rateLimitMessage ?? "")
        } catch let error as APIError where error.code == .invalidResetCode {
            resetCode = ""
            wrongCodeAttempts += 1
            fail(isResetCodeLocked
                ? "That code is incorrect or has expired. Too many tries, so this code no longer works. Send a new code to try again."
                : "That code is incorrect or has expired.")
        } catch {
            resetCode = ""
            fail("Something went wrong. Try again.")
        }
    }

    /// "Save and log in": then resume like any log in.
    func saveNewPassword() async {
        guard canSaveNewPassword, let resetToken else { return }
        if let issued = resetTokenIssuedAt, now().timeIntervalSince(issued) >= Self.resetTokenLifetime {
            isShowingResetExpired = true
            return
        }
        await authenticate { [auth, trimmedEmail, resetNewPassword, resetConfirmPassword] in
            try await auth.resetPassword(
                email: trimmedEmail, token: resetToken,
                newPassword: resetNewPassword, confirmPassword: resetConfirmPassword
            )
        }
    }

    // MARK: Profile

    func submitGender() async {
        guard let gender else { return }
        var patch = ProfilePatch()
        if gender != saved.gender { patch.gender = gender }
        if showGenderOnProfile != saved.showGenderOnProfile { patch.showGenderOnProfile = showGenderOnProfile }
        if let me = await save(patch, field: "gender") { follow(me.onboardingStep) }
    }

    func submitInterestedIn() async {
        guard canSubmitInterestedIn else { return }
        var patch = ProfilePatch()
        let ordered = Gender.allCases.filter(interestedIn.contains)
        if Set(ordered) != Set(saved.interestedIn) { patch.interestedIn = ordered }
        if let me = await save(patch, field: "interestedIn") { follow(me.onboardingStep) }
    }

    func toggleInterest(_ value: Gender) {
        if interestedIn.contains(value) {
            interestedIn.remove(value)
        } else {
            interestedIn.insert(value)
        }
    }

    // MARK: Dating settings

    /// How You Date Continue: Agent goes to consent; Discovery and Manual finish onboarding.
    func submitDatingMode() async {
        guard datingMode != .agent else {
            path.append(.meetAgent)
            return
        }
        // Mode only: consent is separate. Leaving Agent mode already stops the agent, and
        // keeping consent means switching back to Agent later doesn't ask again.
        if await saveSettings(DatingSettingsPatch(mode: datingMode)) { outcome = .finished }
    }

    /// "Turn on my agent": records consent, then boundaries.
    func turnOnAgent() async {
        let patch = DatingSettingsPatch(mode: .agent, agentOptIn: true, agentConsentVersion: AgentConsent.version)
        if await saveSettings(patch) { path.append(.agentBoundaries) }
    }

    /// "Not now": Discovery without the agent.
    func declineAgent() async {
        datingMode = .discovery
        if await saveSettings(DatingSettingsPatch(mode: .discovery, agentOptIn: false)) { outcome = .finished }
    }

    func submitBoundaries() async {
        if await saveSettings(DatingSettingsPatch(sharedTopics: sharedTopics.ordered)) { outcome = .finished }
    }

    /// Skip: keep the defaults (all topics off).
    func skipBoundaries() {
        outcome = .finished
    }

    // MARK: Session

    func clearError() {
        isEmailTaken = false
        errorMessage = nil
        emailError = nil
        passwordError = nil
        confirmPasswordError = nil
        countryError = nil
    }

    /// "Log out" from the finished state: back to Welcome with a clean form.
    func logOutToWelcome() async {
        await signOut()
        email = ""
        newPassword = ""
        firstName = ""
        hasAgreedToRules = false
        photoSlot = .empty
        pendingPhoto = nil
        outcome = .inProgress
    }

    // MARK: Add photo

    /// Prepares the picked photo on device (upright JPEG, ≤ 2048 px, no location data),
    /// then uploads it. The slot shows it at once, dimmed, while it uploads.
    func addPhoto(from raw: Data) async {
        errorMessage = nil
        let prepared: Data
        do {
            prepared = try await Task.detached(priority: .userInitiated) {
                try PhotoPreparer.prepare(raw)
            }.value
        } catch {
            photoFailed("Use a JPEG, PNG or WebP photo.")
            return
        }
        guard prepared.count <= PhotoPreparer.maxBytes else {
            photoFailed("This photo is too large. Choose one under 15 MB.")
            return
        }
        await upload(LocalPhoto(jpeg: prepared))
    }

    /// Network error → Try again on the dimmed photo.
    func retryPhotoUpload() async {
        guard let pendingPhoto else { return }
        await upload(pendingPhoto)
    }

    var canSubmitPhoto: Bool { photoSlot.isAdded }

    /// Continue: the server names the next step (How You Date).
    func submitPhoto() async {
        guard canSubmitPhoto else { return }
        if let response = await save(ProfilePatch(), field: "photo") {
            applyPhotos(response.photos)
            follow(response.onboardingStep)
        }
    }

    private func upload(_ photo: LocalPhoto) async {
        errorMessage = nil
        pendingPhoto = photo
        photoSlot = .uploading(photo, progress: 0)
        do {
            _ = try await photos.upload(jpeg: photo.jpeg) { [weak self] fraction in
                Task { @MainActor in self?.setUploadProgress(fraction, for: photo) }
            }
            photoSlot = .added(.local(photo))
            pendingPhoto = nil
        } catch let error as APIError {
            switch error.code {
            case .unsupportedPhoto:
                photoFailed("Use a JPEG, PNG or WebP photo.")
            case .fileTooLarge:
                photoFailed("This photo is too large. Choose one under 15 MB.")
            case .photoLimitReached:
                // Already has photos (another device): nothing to add, so carry on.
                photoSlot = .added(.local(photo))
                pendingPhoto = nil
            case .unauthorized:
                await sessionExpired()
            default:
                if error.statusCode >= 500 {
                    networkFailure(photo)
                } else {
                    photoFailed("Something went wrong. Try again.")
                }
            }
        } catch {
            networkFailure(photo)
        }
    }

    private func setUploadProgress(_ fraction: Double, for photo: LocalPhoto) {
        guard case .uploading(let current, _) = photoSlot, current == photo else { return }
        photoSlot = .uploading(photo, progress: fraction)
    }

    /// Too large or wrong format: the slot goes back to Empty.
    private func photoFailed(_ message: String) {
        photoSlot = .empty
        pendingPhoto = nil
        fail(message)
    }

    /// The photo stays, dimmed, with Try again.
    private func networkFailure(_ photo: LocalPhoto) {
        photoSlot = .failed(photo)
        fail("Couldn't upload. Check your connection and try again.")
    }

    /// The server already has a photo (resumed past this step, or came back to it).
    private func applyPhotos(_ list: [Photo]) {
        guard let main = list.min(by: { $0.position < $1.position }) else { return }
        if case .added(.local) = photoSlot { return } // keep the sharper local copy
        photoSlot = .added(.remote(main.url))
    }

    /// Signs out and returns to Welcome.
    func signOut() async {
        await auth.signOut()
        session = nil
        password = ""
        path = []
    }

    // MARK: Private

    private func authenticate(_ call: () async throws -> AuthResult) async {
        clearError()
        sessionNotice = nil
        isSaving = true
        defer { isSaving = false }
        do {
            session = try await call().session
            if (try? await syncWithServer()) == nil { path = [.gender] }
        } catch let error as APIError {
            switch error.code {
            case .unauthorized:
                passwordError = "Email or password is incorrect."
            case .weakPassword:
                passwordError = "Use at least 8 characters."
            case .validationFailed:
                // Server text is user-facing: show it exactly as received.
                emailError = error.messages(for: "email").first
                passwordError = error.messages(for: "password").first
                confirmPasswordError = error.messages(for: "confirmPassword").first
                if emailError == nil, passwordError == nil, confirmPasswordError == nil {
                    errorMessage = "Check your details and try again."
                }
            case .invalidResetToken:
                // The reset expired or was used. The alert's OK returns to the email step.
                isShowingResetExpired = true
            case .tooManyRequests:
                errorMessage = error.rateLimitMessage
            default:
                errorMessage = error == .featureUnavailable
                    ? "This isn't available yet."
                    : "Something went wrong. Try again."
            }
            errorCount += 1
        } catch {
            fail("Couldn't connect. Check your connection and try again.")
        }
    }

    private func requestResetCode() async -> Bool {
        clearError()
        isSaving = true
        defer { isSaving = false }
        do {
            try await auth.requestPasswordReset(email: trimmedEmail)
            wrongCodeAttempts = 0
            resendAvailableAt = now().addingTimeInterval(Self.resendDelay)
            return true
        } catch let error as APIError where error == .featureUnavailable {
            fail("Password reset isn't available yet.")
            return false
        } catch let error as APIError where error.code == .tooManyRequests {
            fail(error.rateLimitMessage ?? "")
            return false
        } catch {
            fail("Something went wrong. Try again.")
            return false
        }
    }

    private func apply(_ profile: Profile) {
        saved = profile
        if let name = profile.displayName { firstName = name }
        if let dob = profile.dateOfBirth.flatMap(BirthDate.date(from:)) { dateOfBirth = dob }
        if let country = profile.country { self.country = country }
        gender = profile.gender
        showGenderOnProfile = profile.showGenderOnProfile
        interestedIn = Set(profile.interestedIn)
    }

    private func apply(_ settings: DatingSettings) {
        savedSettings = settings
        if let mode = settings.mode { datingMode = mode }
        sharedTopics = AgentTopicSelection(settings.sharedTopics)
    }

    private func saveSettings(_ patch: DatingSettingsPatch) async -> Bool {
        errorMessage = nil
        isSaving = true
        defer { isSaving = false }
        do {
            savedSettings = try await datingSettings.update(patch)
            return true
        } catch let error as APIError where error.code == .agentConsentRequired {
            // Only reachable through a client bug: Meet Your Agent always sends mode and opt-in together.
            fail("Turn on your agent first, then try again.")
            return false
        } catch let error as APIError where error.code == .unauthorized {
            await sessionExpired()
            return false
        } catch {
            fail("Something went wrong. Try again.")
            return false
        }
    }

    /// Sends a profile patch (`PATCH /me`) and returns the /me response to route from.
    /// With nothing to send, asks `GET /me` instead, so routing still comes from the server.
    /// Returns nil on failure (the error is already shown).
    private func save(_ patch: ProfilePatch, field: String) async -> MeResponse? {
        errorMessage = nil
        isSaving = true
        defer { isSaving = false }
        do {
            let response = patch.isEmpty ? try await me.fetchMe() : try await service.updateMyProfile(patch)
            saved = response.profile
            return response
        } catch let error as APIError {
            switch error.code {
            case .unauthorized:
                await sessionExpired()
            case .validationFailed:
                // Server text is user-facing: show it exactly as received.
                fail(error.messages(for: field).first ?? error.fields.first?.message ?? "Check this and try again.")
            default:
                fail("Something went wrong. Try again.")
            }
            return nil
        } catch {
            fail("Couldn't connect. Check your connection and try again.")
            return nil
        }
    }

    /// Discover answered ONBOARDING_INCOMPLETE: go back to the step the server names.
    func resumeOnboarding() async {
        outcome = .inProgress
        if (try? await syncWithServer()) == nil { path = [.gender] }
    }

    /// A request after onboarding couldn't refresh the session: back to Welcome with a notice.
    func endExpiredSession() async {
        outcome = .inProgress
        await sessionExpired()
    }

    /// Refresh failed: back to Welcome with a notice. The email stays filled in.
    private func sessionExpired() async {
        await signOut()
        sessionNotice = "Your session ended. Log in again."
    }

    private func fail(_ message: String) {
        errorMessage = message
        errorCount += 1
    }
}
