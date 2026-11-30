import Foundation
import Testing
@testable import AIDating

struct SettingsModelTests {
    private static let agent = DatingSettings(mode: .agent, agentOptIn: true, agentConsentVersion: AgentConsent.version, sharedTopics: [.job])
    private static let discoveryNoConsent = DatingSettings(mode: .discovery, agentOptIn: false, agentConsentVersion: nil, sharedTopics: [])

    private func makeModel(_ settings: DatingSettings, account: MockAccountService = MockAccountService(),
                           onDeleted: @escaping () -> Void = {}) async -> (SettingsModel, MockDatingSettingsService) {
        let service = MockDatingSettingsService(settings: settings)
        let model = SettingsModel(datingSettings: service, account: account, onAccountDeleted: onDeleted)
        await model.load()
        return (model, service)
    }

    @Test func leavingAgentSendsTheModeOnlySoConsentStays() async {
        let (model, service) = await makeModel(Self.agent)
        #expect(await model.changeMode(to: .manual) == .saved)
        #expect(await service.receivedPatches == [DatingSettingsPatch(mode: .manual)])
        #expect(model.mode == .manual)
        #expect(model.settings?.agentOptIn == true)
    }

    @Test func choosingAgentWithConsentOnFileSavesDirectly() async {
        let consented = DatingSettings(mode: .discovery, agentOptIn: true, agentConsentVersion: AgentConsent.version, sharedTopics: [])
        let (model, service) = await makeModel(consented)
        #expect(await model.changeMode(to: .agent) == .saved)
        #expect(await service.receivedPatches == [DatingSettingsPatch(mode: .agent)])
    }

    @Test func choosingAgentWithoutConsentAsksFirstAndSavesNothing() async {
        let (model, service) = await makeModel(Self.discoveryNoConsent)
        #expect(await model.changeMode(to: .agent) == .needsConsent)
        #expect(await service.receivedPatches.isEmpty)
        #expect(await model.turnOnAgent())
        #expect(await service.receivedPatches == [DatingSettingsPatch(mode: .agent, agentOptIn: true, agentConsentVersion: AgentConsent.version)])
        #expect(model.mode == .agent)
    }

    @Test func savingTopicsSendsThemInStableOrder() async {
        let (model, service) = await makeModel(Self.agent)
        var topics = model.sharedTopics
        topics[.faith] = true
        #expect(await model.saveTopics(topics))
        #expect(await service.receivedPatches == [DatingSettingsPatch(sharedTopics: [.job, .faith])])
    }

    @Test func deletingTheAccountHandsBackToWelcome() async {
        var deleted = false
        let account = MockAccountService()
        let (model, _) = await makeModel(Self.agent, account: account, onDeleted: { deleted = true })
        await model.deleteAccount()
        #expect(deleted)
        #expect(await account.deleteCount == 1)
    }

    @Test func deleteNotAvailableYetShowsAMessage() async {
        var deleted = false
        let account = MockAccountService(failingWith: APIError(statusCode: 404, code: .notFound))
        let (model, _) = await makeModel(Self.agent, account: account, onDeleted: { deleted = true })
        await model.deleteAccount()
        #expect(!deleted)
        #expect(model.errorMessage == "Deleting your account isn't available yet.")
    }

    @Test(arguments: [("ada@mail.com", "a•••@mail.com"), ("x@y.co", "x•••@y.co"), ("noatsign", "noatsign")])
    func emailIsMasked(email: String, masked: String) {
        #expect(SettingsScreen.masked(email) == masked)
    }

    @Test func changingThePasswordSucceeds() async {
        let account = MockAccountService()
        let (model, _) = await makeModel(Self.agent, account: account)
        #expect(await model.changePassword(current: "oldpassword", new: "newpassword"))
        #expect(await account.passwordChanges.first?.new == "newpassword")
    }

    @Test func wrongCurrentPasswordShowsTheServerTextAndDoesNotLogOut() async {
        var expired = false
        let account = MockAccountService()
        await account.failPasswordChange(with: APIError(
            statusCode: 400, code: .invalidCurrentPassword,
            fields: [APIFieldError(path: "currentPassword", message: "Your current password is incorrect.")]
        ))
        let service = MockDatingSettingsService(settings: Self.agent)
        let model = SettingsModel(datingSettings: service, account: account, onSessionExpired: { expired = true })
        #expect(!(await model.changePassword(current: "wrong", new: "newpassword")))
        #expect(model.currentPasswordError == "Your current password is incorrect.")
        #expect(!expired)
    }
}
