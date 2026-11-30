import Foundation
import Testing
@testable import AIDating

struct APIErrorTests {
    private func decode(_ json: String) throws -> APIError {
        try JSONDecoder().decode(APIError.self, from: Data(json.utf8))
    }

    @Test func decodesValidationFieldsByPath() throws {
        let error = try decode(#"{"statusCode":400,"code":"VALIDATION_FAILED","message":"Validation failed","fields":[{"path":"displayName","message":"Too long"},{"path":"interestedIn.1","message":"Duplicate"}]}"#)
        #expect(error.code == .validationFailed)
        #expect(error.messages(for: "displayName") == ["Too long"])
        #expect(error.messages(for: "interestedIn") == ["Duplicate"])
        #expect(error.messages(for: "bio").isEmpty)
    }

    @Test(arguments: [("UNDER_18", APIErrorCode.underAge), ("DOB_LOCKED", .dateOfBirthLocked), ("INTERNAL", .internalError), ("NOT_FOUND", .notFound)])
    func decodesKnownCodes(raw: String, expected: APIErrorCode) throws {
        let error = try decode(#"{"statusCode":400,"code":"\#(raw)","message":"x"}"#)
        #expect(error.code == expected)
    }

    @Test func unknownCodeDecodesAsUnknown() throws {
        let error = try decode(#"{"statusCode":418,"code":"TEAPOT","message":"x"}"#)
        #expect(error.code == .unknown)
    }

    @Test(arguments: [(403, APIErrorCode.forbidden), (409, .conflict), (400, .badRequest), (503, .internalError)])
    func fallsBackToStatusCodeWhenCodeMissing(status: Int, expected: APIErrorCode) throws {
        let error = try decode(#"{"statusCode":\#(status),"message":"x"}"#)
        #expect(error.code == expected)
    }
}

struct ProfileDecodingTests {
    @Test func decodesCountryFromNewSignUpDraft() throws {
        let json = #"{"status":"draft","displayName":"Ada","dateOfBirth":"1998-03-12","dateOfBirthLocked":true,"country":"NG","gender":null,"showGenderOnProfile":true,"interestedIn":[],"bio":null}"#
        let profile = try JSONDecoder().decode(Profile.self, from: Data(json.utf8))
        #expect(profile.country == "NG")
        #expect(profile.dateOfBirthLocked)
    }
}

struct DatingSettingsDecodingTests {
    @Test func decodesServerDefaultsAndIgnoresConsentTimestamp() throws {
        let json = #"{"mode":null,"agentOptIn":false,"agentConsentAt":null,"agentConsentVersion":null,"sharedTopics":[]}"#
        let settings = try JSONDecoder().decode(DatingSettings.self, from: Data(json.utf8))
        #expect(settings == .empty)
    }

    @Test func decodesAgentSettings() throws {
        let json = #"{"mode":"agent","agentOptIn":true,"agentConsentAt":"2026-11-27T18:00:00.000Z","agentConsentVersion":"2026-11-27","sharedTopics":["job","family_plans"]}"#
        let settings = try JSONDecoder().decode(DatingSettings.self, from: Data(json.utf8))
        #expect(settings.mode == .agent)
        #expect(settings.sharedTopics == [.job, .familyPlans])
    }

    @Test func patchEncodesOnlyChangedFields() throws {
        let data = try JSONEncoder().encode(DatingSettingsPatch(sharedTopics: [.faith]))
        #expect(String(decoding: data, as: UTF8.self) == #"{"sharedTopics":["faith"]}"#)
    }
}

struct MeResponseDecodingTests {
    @Test func decodesMeWithStep() throws {
        let json = #"{"user":{"id":"u1","email":"ada@example.com"},"profile":{"status":"draft","displayName":"Ada","dateOfBirth":"1998-03-12","dateOfBirthLocked":true,"country":"NG","gender":"woman","showGenderOnProfile":true,"interestedIn":[],"bio":null},"datingSettings":{"mode":null,"agentOptIn":false,"agentConsentAt":null,"agentConsentVersion":null,"sharedTopics":[]},"onboardingStep":"interested_in"}"#
        let me = try JSONDecoder().decode(MeResponse.self, from: Data(json.utf8))
        #expect(me.onboardingStep == .interestedIn)
        #expect(me.profile.gender == .woman)
        #expect(me.user.email == "ada@example.com")
    }

    @Test func rateLimitShowsTheServerMessage() throws {
        let json = #"{"statusCode":429,"code":"TOO_MANY_REQUESTS","message":"Too many attempts. Wait a minute and try again."}"#
        let error = try JSONDecoder().decode(APIError.self, from: Data(json.utf8))
        #expect(error.code == .tooManyRequests)
        #expect(error.rateLimitMessage == "Too many attempts. Wait a minute and try again.")
        #expect(APIError(statusCode: 429).code == .tooManyRequests)
        #expect(APIError(statusCode: 500).rateLimitMessage == nil)
    }
}
