import Foundation
import Testing
@testable import AIDating

/// `GET /me` that always answers with the same response (photos come from `photos`).
private actor FixedMeService: MeService {
    var response: MeResponse
    let photos: MockPhotosService?
    private(set) var fetchCount = 0

    init(_ response: MeResponse, photos: MockPhotosService? = nil) {
        self.response = response
        self.photos = photos
    }

    func fetchMe() async throws -> MeResponse {
        fetchCount += 1
        let list = await photos?.list ?? response.photos
        return MeResponse(user: response.user, profile: response.profile, datingSettings: response.datingSettings,
                          onboardingStep: response.onboardingStep, photos: list, card: response.card)
    }
}

struct ProfileModelTests {
    private static let profile = Profile(
        status: .complete, displayName: "Ada", dateOfBirth: "1998-03-12", dateOfBirthLocked: true, country: "NG",
        gender: .woman, showGenderOnProfile: true, interestedIn: [.man], bio: "Hi"
    )
    private static let me = MeResponse(
        user: .init(id: "u1", email: "a@b.co"), profile: profile, datingSettings: .empty, onboardingStep: .done,
        card: PersonCard(userId: "u1", displayName: "Ada", age: 28, gender: .woman, bio: "Hi", photoUrl: nil)
    )

    private static func photo(_ id: String, _ position: Int) -> Photo {
        Photo(id: id, url: URL(string: "https://example.test/\(id).jpg")!, position: position, width: 1200, height: 1500)
    }

    private func makeModel(photos: [Photo] = []) -> (ProfileModel, MockProfileService, MockPhotosService) {
        let photoService = MockPhotosService(existing: photos)
        let profileService = MockProfileService(profile: Self.profile)
        let model = ProfileModel(me: FixedMeService(Self.me, photos: photoService), profile: profileService, photos: photoService)
        return (model, profileService, photoService)
    }

    @Test func draftSendsOnlyChangedFields() {
        var draft = ProfileDraft(Self.profile)
        #expect(draft.patch(from: Self.profile).isEmpty)
        draft.displayName = "  Adaeze "
        draft.bio = ""
        draft.interestedIn = [.man, .woman]
        let patch = draft.patch(from: Self.profile)
        #expect(patch == ProfilePatch(displayName: "Adaeze", interestedIn: [.woman, .man], bio: ""))
        #expect(ProfileDraft.highlights(for: patch) == [.name, .bio])
    }

    @Test(arguments: [("", false), (String(repeating: "a", count: 51), false), ("Ada", true)])
    func draftValidatesName(name: String, valid: Bool) {
        var draft = ProfileDraft(Self.profile)
        draft.displayName = name
        #expect(draft.isValid == valid)
    }

    @Test func saveSendsThePatchAndFlashesTheChangedParts() async {
        let (model, profileService, _) = makeModel()
        await model.refresh()
        var draft = ProfileDraft(Self.profile)
        draft.bio = "New bio"
        let saved = await model.save(draft)
        #expect(saved)
        #expect(await profileService.receivedPatches == [ProfilePatch(bio: "New bio")])
        #expect(model.highlighted == [.bio])
        #expect(model.highlightID == 1)
    }

    @Test func refreshLoadsCardAndPhotosInOrder() async {
        let (model, _, _) = makeModel(photos: [Self.photo("b", 1), Self.photo("a", 0)])
        await model.refresh()
        #expect(model.phase == .ready)
        #expect(model.card?.displayName == "Ada")
        #expect(model.photos.map(\.id) == ["a", "b"])
    }

    @Test func addingAPhotoAppendsIt() async {
        let (model, _, _) = makeModel(photos: [Self.photo("a", 0)])
        await model.refresh()
        await model.addPhoto(from: PhotoStepTests.samplePNG(width: 400, height: 500, withGPS: false))
        #expect(model.photos.count == 2)
        #expect(model.pendingPhoto == nil)
        #expect(model.highlighted == [.photo])
    }

    @Test func networkFailureKeepsThePendingPhotoForRetry() async {
        let (model, _, photos) = makeModel()
        await model.refresh()
        await photos.failNext(with: URLError(.timedOut))
        await model.addPhoto(from: PhotoStepTests.samplePNG(width: 400, height: 500, withGPS: false))
        #expect(model.pendingPhoto?.failed == true)
        #expect(model.photoError == "Couldn't upload. Check your connection and try again.")
        await model.retryPhotoUpload()
        #expect(model.pendingPhoto == nil)
        #expect(model.photos.count == 1)
    }

    @Test func makingAPhotoMainReordersIt() async {
        let (model, _, _) = makeModel(photos: [Self.photo("a", 0), Self.photo("b", 1), Self.photo("c", 2)])
        await model.refresh()
        await model.movePhoto(Self.photo("c", 2), to: 0)
        #expect(model.photos.map(\.id) == ["c", "a", "b"])
        #expect(model.photos.map(\.position) == [0, 1, 2])
    }

    @Test func deletingMovesLaterPhotosUp() async {
        let (model, _, _) = makeModel(photos: [Self.photo("a", 0), Self.photo("b", 1)])
        await model.refresh()
        await model.deletePhoto(Self.photo("a", 0))
        #expect(model.photos.map(\.id) == ["b"])
        #expect(model.photos.first?.position == 0)
    }

    @Test func atMostSixPhotos() async {
        let six = (0..<6).map { Self.photo("p\($0)", $0) }
        let (model, _, photos) = makeModel(photos: six)
        await model.refresh()
        #expect(!model.canAddPhoto)
        await model.addPhoto(from: PhotoStepTests.samplePNG(width: 400, height: 500, withGPS: false))
        #expect(await photos.uploads.isEmpty)
    }
}
