import Foundation
import Observation

/// My Profile, Edit Profile and its photo grid. `GET /me` is the source: `card` is how
/// other people see you, `profile` feeds the edit sheet, `photos` the photo grid.
@Observable
final class ProfileModel {
    enum Phase: Equatable {
        case loading, ready, failed
    }

    /// A photo being added in the grid: shown at once with a progress ring, or failed.
    struct PendingPhoto: Equatable {
        let photo: LocalPhoto
        var progress: Double
        var failed = false
    }

    static let maxPhotos = 6

    private(set) var phase: Phase = .loading
    private(set) var me: MeResponse?
    private(set) var photos: [Photo] = []
    private(set) var pendingPhoto: PendingPhoto?
    private(set) var photoError: String?
    private(set) var isSaving = false
    private(set) var saveError: String?
    /// Fields to flash on My Profile after a save; `highlightID` changes each time.
    private(set) var highlighted: Set<ProfileField> = []
    private(set) var highlightID = 0

    /// "Couldn't save. Try again." under the Edit Profile section whose last save failed.
    private(set) var detailErrors: [DetailSection: String] = [:]

    var card: PersonCard? { me?.card }
    var details: ProfileDetails { me?.profile.details ?? .empty }
    var profile: Profile? { me?.profile }
    var canAddPhoto: Bool { photos.count < Self.maxPhotos && pendingPhoto == nil }

    private let meService: any MeService
    private let profileService: any ProfileService
    private let photosService: any PhotosService
    private let onSessionExpired: () -> Void

    init(
        me: any MeService,
        profile: any ProfileService,
        photos: any PhotosService,
        onSessionExpired: @escaping () -> Void = {}
    ) {
        meService = me
        profileService = profile
        photosService = photos
        self.onSessionExpired = onSessionExpired
    }

    // MARK: Load

    /// On appear and when the app returns to the foreground: photo links expire after an hour.
    func refresh() async {
        if phase == .failed { phase = .loading }
        do {
            apply(try await meService.fetchMe())
            phase = .ready
        } catch {
            if handleSessionExpiry(error) { return }
            if me == nil { phase = .failed }
        }
    }

    // MARK: Edit

    /// Sends only the changed fields. True on success; on failure `saveError` is set.
    func save(_ draft: ProfileDraft) async -> Bool {
        guard let profile else { return false }
        let patch = draft.patch(from: profile)
        guard !patch.isEmpty else { return true }
        saveError = nil
        isSaving = true
        defer { isSaving = false }
        do {
            apply(try await profileService.updateMyProfile(patch))
            flash(ProfileDraft.highlights(for: patch))
            return true
        } catch let error as APIError where error.code == .validationFailed {
            // Server text is user-facing.
            saveError = error.fields.first?.message ?? "Check your details and try again."
            return false
        } catch {
            if handleSessionExpiry(error) { return false }
            saveError = "Couldn't save. Check your connection and try again."
            return false
        }
    }

    // MARK: Details

    /// Saves one detail when its sub-screen closes. On failure the row keeps the old value
    /// (it reads from the last good /me) and the section shows the error.
    func saveDetail(_ patch: DetailPatch) async {
        detailErrors[patch.section] = nil
        do {
            apply(try await profileService.updateDetail(patch))
        } catch {
            if handleSessionExpiry(error) { return }
            detailErrors[patch.section] = String(localized: "Couldn't save. Try again.")
        }
    }

    // MARK: Photos

    func addPhoto(from raw: Data) async {
        guard canAddPhoto else { return }
        photoError = nil
        let prepared: Data
        do {
            prepared = try await Task.detached(priority: .userInitiated) {
                try PhotoPreparer.prepare(raw)
            }.value
        } catch {
            photoError = "Use a JPEG, PNG or WebP photo."
            return
        }
        await upload(LocalPhoto(jpeg: prepared))
    }

    func retryPhotoUpload() async {
        guard let pendingPhoto, pendingPhoto.failed else { return }
        await upload(pendingPhoto.photo)
    }

    func discardFailedPhoto() {
        pendingPhoto = nil
        photoError = nil
    }

    func deletePhoto(_ photo: Photo) async {
        photoError = nil
        await updatePhotos { try await self.photosService.delete(photo.id) }
    }

    /// Moves a photo to `index` (0 = main photo).
    func movePhoto(_ photo: Photo, to index: Int) async {
        guard let from = photos.firstIndex(of: photo), from != index, photos.indices.contains(index) else { return }
        var reordered = photos
        reordered.remove(at: from)
        reordered.insert(photo, at: index)
        let previous = photos
        photos = reordered // optimistic: the grid moves at once
        do {
            photos = try await photosService.reorder(reordered.map(\.id))
            await refreshCard()
        } catch let error as APIError where error.code == .photoOrderMismatch {
            photos = previous
            await refresh() // someone changed photos elsewhere: start from the server's list
        } catch {
            photos = previous
            if handleSessionExpiry(error) { return }
            photoError = "Couldn't move the photo. Try again."
        }
    }

    private func upload(_ photo: LocalPhoto) async {
        pendingPhoto = PendingPhoto(photo: photo, progress: 0)
        do {
            let list = try await photosService.upload(jpeg: photo.jpeg) { [weak self] fraction in
                Task { @MainActor in
                    guard let self, self.pendingPhoto?.photo == photo else { return }
                    self.pendingPhoto?.progress = fraction
                }
            }
            photos = list
            pendingPhoto = nil
            flash([.photo])
            await refreshCard()
        } catch let error as APIError where error.code == .unsupportedPhoto {
            pendingPhoto = nil
            photoError = "Use a JPEG, PNG or WebP photo."
        } catch let error as APIError where error.code == .fileTooLarge {
            pendingPhoto = nil
            photoError = "This photo is too large. Choose one under 15 MB."
        } catch let error as APIError where error.code == .photoLimitReached {
            pendingPhoto = nil
            photoError = "You can add up to 6 photos."
        } catch {
            if handleSessionExpiry(error) { return }
            pendingPhoto?.failed = true
            photoError = "Couldn't upload. Check your connection and try again."
        }
    }

    private func updatePhotos(_ call: @escaping () async throws -> [Photo]) async {
        do {
            photos = try await call()
            flash([.photo])
            await refreshCard()
        } catch {
            if handleSessionExpiry(error) { return }
            photoError = "Something went wrong. Try again."
        }
    }

    /// The card's main photo follows the photo list; fetch it again after photo changes.
    private func refreshCard() async {
        if let response = try? await meService.fetchMe() { apply(response) }
    }

    // MARK: Helpers

    private func apply(_ response: MeResponse) {
        me = response
        photos = response.photos.sorted { $0.position < $1.position }
    }

    private func flash(_ fields: Set<ProfileField>) {
        guard !fields.isEmpty else { return }
        highlighted = fields
        highlightID += 1
    }

    private func handleSessionExpiry(_ error: any Error) -> Bool {
        guard let error = error as? APIError, error.code == .unauthorized else { return false }
        onSessionExpired()
        return true
    }
}
