import Foundation
import Observation

/// Settings, Dating Mode and the settings copy of Agent Boundaries.
@Observable
final class SettingsModel {
    enum ModeChange: Equatable {
        case saved
        /// Agent mode needs consent first: show the consent screen.
        case needsConsent
        case failed
    }

    private(set) var settings: DatingSettings?
    private(set) var isSaving = false
    private(set) var errorMessage: String?
    private(set) var isDeletingAccount = false
    /// Change password field errors (server text, shown under the matching field).
    private(set) var currentPasswordError: String?
    private(set) var newPasswordError: String?
    private(set) var passwordErrorCount = 0

    private let datingSettings: any DatingSettingsService
    private let account: any AccountService
    private let onSessionExpired: () -> Void
    private let onAccountDeleted: () -> Void

    init(
        datingSettings: any DatingSettingsService,
        account: any AccountService,
        onSessionExpired: @escaping () -> Void = {},
        onAccountDeleted: @escaping () -> Void = {}
    ) {
        self.datingSettings = datingSettings
        self.account = account
        self.onSessionExpired = onSessionExpired
        self.onAccountDeleted = onAccountDeleted
    }

    var mode: DatingMode? { settings?.mode }
    var sharedTopics: AgentTopicSelection { AgentTopicSelection(settings?.sharedTopics ?? []) }

    func load() async {
        do {
            settings = try await datingSettings.fetch()
        } catch {
            _ = handleSessionExpiry(error)
        }
    }

    func clearError() {
        errorMessage = nil
    }

    // MARK: Dating Mode

    /// Leaving Agent sends the mode only, so consent stays and coming back doesn't ask again.
    /// Choosing Agent without consent returns `.needsConsent` and saves nothing.
    func changeMode(to mode: DatingMode) async -> ModeChange {
        guard mode != settings?.mode else { return .saved }
        if mode == .agent, settings?.agentOptIn != true { return .needsConsent }
        return await save(DatingSettingsPatch(mode: mode)) ? .saved : .failed
    }

    /// Consent screen → "Turn on my agent": consent and Agent mode in one save.
    func turnOnAgent() async -> Bool {
        await save(DatingSettingsPatch(mode: .agent, agentOptIn: true, agentConsentVersion: AgentConsent.version))
    }

    // MARK: Agent boundaries

    func saveTopics(_ topics: AgentTopicSelection) async -> Bool {
        await save(DatingSettingsPatch(sharedTopics: topics.ordered))
    }

    // MARK: Change password

    static let minimumPasswordLength = 8

    /// True when saved; the new session is already stored.
    func changePassword(current: String, new: String) async -> Bool {
        errorMessage = nil
        currentPasswordError = nil
        newPasswordError = nil
        isSaving = true
        defer { isSaving = false }
        do {
            try await account.changePassword(current: current, new: new)
            return true
        } catch let error as APIError {
            switch error.code {
            case .invalidCurrentPassword:
                currentPasswordError = error.messages(for: "currentPassword").first ?? "Your current password is incorrect."
            case .weakPassword:
                newPasswordError = "Use at least \(Self.minimumPasswordLength) characters."
            case .validationFailed:
                newPasswordError = error.messages(for: "newPassword").first ?? error.fields.first?.message ?? "Check this and try again."
            case .unauthorized:
                onSessionExpired()
                return false
            default:
                errorMessage = "Something went wrong. Try again."
            }
            passwordErrorCount += 1
            return false
        } catch {
            errorMessage = "Couldn't connect. Check your connection and try again."
            passwordErrorCount += 1
            return false
        }
    }

    func clearPasswordErrors() {
        currentPasswordError = nil
        newPasswordError = nil
        errorMessage = nil
    }

    // MARK: Delete account

    func deleteAccount() async {
        errorMessage = nil
        isDeletingAccount = true
        defer { isDeletingAccount = false }
        do {
            try await account.deleteAccount()
            onAccountDeleted()
        } catch let error as APIError where error.statusCode == 404 {
            errorMessage = "Deleting your account isn't available yet."
        } catch {
            if handleSessionExpiry(error) { return }
            errorMessage = "Couldn't delete your account. Check your connection and try again."
        }
    }

    // MARK: Helpers

    private func save(_ patch: DatingSettingsPatch) async -> Bool {
        errorMessage = nil
        isSaving = true
        defer { isSaving = false }
        do {
            settings = try await datingSettings.update(patch)
            return true
        } catch let error as APIError where error.code == .agentConsentRequired {
            errorMessage = "Turn on your agent first, then try again."
            return false
        } catch {
            if handleSessionExpiry(error) { return false }
            errorMessage = "Couldn't save. Check your connection and try again."
            return false
        }
    }

    private func handleSessionExpiry(_ error: any Error) -> Bool {
        guard let error = error as? APIError, error.code == .unauthorized else { return false }
        onSessionExpired()
        return true
    }
}
