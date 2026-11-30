import Foundation
import Testing
@testable import AIDating

struct ProfileDetailsTests {
    @Test func decodesDetailsFromTheProfileObject() throws {
        let json = #"{"status":"complete","displayName":"Amara","dateOfBirth":"1997-03-12","dateOfBirthLocked":true,"gender":"woman","showGenderOnProfile":true,"interestedIn":["man"],"bio":null,"country":"NG","relationshipGoal":"long_term","heightCm":155,"jobTitle":"Product designer","education":null,"hometown":"Ibadan","area":"Yaba, Lagos","languages":["english","yoruba"],"religion":"christian","drinking":"sometimes","smoking":null,"hasChildren":"no","familyPlans":"want","interests":["afrobeats"],"prompts":[{"promptId":"perfect_sunday","answer":"Church, then suya."}]}"#
        let profile = try JSONDecoder().decode(Profile.self, from: Data(json.utf8))
        #expect(profile.details.relationshipGoal == "long_term")
        #expect(profile.details.heightCm == 155)
        #expect(profile.details.education == nil)
        #expect(profile.details.languages == ["english", "yoruba"])
        #expect(profile.details.prompts == [PromptAnswer(promptId: "perfect_sunday", answer: "Church, then suya.")])
    }

    @Test func lightCardHasEmptyDetails() throws {
        let json = #"{"userId":"u1","displayName":"Bo","age":31,"gender":null,"bio":null,"photoUrl":"https://example.test/a.jpg"}"#
        let card = try JSONDecoder().decode(PersonCard.self, from: Data(json.utf8))
        #expect(card.isLight)
        #expect(card.allPhotos.count == 1)
    }

    @Test func fullCardDecodesPhotosDetailsAndReasons() throws {
        let json = #"{"userId":"u1","displayName":"Tunde","age":31,"gender":"man","bio":"Hi","photoUrl":"https://example.test/a.jpg","photos":["https://example.test/a.jpg","https://example.test/b.jpg"],"reasons":["You both love live music"],"interests":["live_music"],"heightCm":180}"#
        let card = try JSONDecoder().decode(PersonCard.self, from: Data(json.utf8))
        #expect(!card.isLight)
        #expect(card.allPhotos.count == 2)
        #expect(card.reasons == ["You both love live music"])
        #expect(card.details.interests == ["live_music"])
        #expect(card.details.heightCm == 180)
    }

    @Test func clearingSendsJSONNull() throws {
        let data = try JSONEncoder().encode(DetailPatch.religion(nil))
        #expect(String(decoding: data, as: UTF8.self) == #"{"religion":null}"#)
        let height = try JSONEncoder().encode(DetailPatch.heightCm(180))
        #expect(String(decoding: height, as: UTF8.self) == #"{"heightCm":180}"#)
    }

    @Test func listsReplaceTheWholeArray() throws {
        let data = try JSONEncoder().encode(DetailPatch.interests(["afrobeats", "travel"]))
        #expect(String(decoding: data, as: UTF8.self) == #"{"interests":["afrobeats","travel"]}"#)
    }

    @Test(arguments: [
        ([String](), nil as String?),
        (["English"], "English"),
        (["English", "Yoruba"], "English, Yoruba"),
        (["English", "Yoruba", "Igbo", "Hausa"], "English, Yoruba +2"),
    ])
    func languageRowShowsTwoThenACount(labels: [String], expected: String?) {
        #expect(DetailFormSections.shortList(labels) == expected)
    }

    @Test func savingADetailUpdatesTheProfile() async {
        let profileService = MockProfileService(profile: .empty)
        let me = MockMeService(profile: profileService, settings: MockDatingSettingsService())
        let model = ProfileModel(me: me, profile: profileService, photos: MockPhotosService())
        await model.refresh()
        await model.saveDetail(.jobTitle("Engineer"))
        #expect(model.details.jobTitle == "Engineer")
        #expect(await profileService.receivedDetails == [.jobTitle("Engineer")])
        #expect(model.detailErrors.isEmpty)
    }

    @Test func failedSaveKeepsTheOldValueAndShowsTheSectionError() async {
        let profileService = MockProfileService(profile: .empty)
        let me = MockMeService(profile: profileService, settings: MockDatingSettingsService())
        let model = ProfileModel(me: me, profile: profileService, photos: MockPhotosService())
        await model.refresh()
        await profileService.failNextDetail(with: URLError(.timedOut))
        await model.saveDetail(.drinking("often"))
        #expect(model.details.drinking == nil)
        #expect(model.detailErrors[.habits] == "Couldn't save. Try again.")
    }

    @Test(arguments: [
        (Gender.man as Gender?, "Lekki, Lagos" as String?, "Man · Lekki, Lagos" as String?),
        (nil, "Lekki, Lagos", "Lekki, Lagos"),
        (.woman, "  ", "Woman"),
        (nil, nil, nil),
    ])
    func identityLineLeavesOutEmptyParts(gender: Gender?, area: String?, expected: String?) {
        #expect(FullProfileView.identityLine(gender: gender, area: area) == expected)
    }
}
