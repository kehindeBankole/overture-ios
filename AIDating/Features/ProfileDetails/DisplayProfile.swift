import Foundation

/// What a full profile view shows: built from another person's card or from your own
/// /me data (My Profile), so both render the same sections.
nonisolated struct DisplayProfile: Equatable, Sendable {
    let name: String
    let age: Int
    let gender: Gender?
    let bio: String?
    let details: ProfileDetails
    /// Main photo first.
    let photos: [URL]
    let reasons: [String]
    let initials: String

    init(person: PersonCard) {
        name = person.displayName
        age = person.age
        gender = person.gender
        bio = person.bio
        details = person.details
        photos = person.allPhotos
        reasons = person.reasons
        initials = person.initials
    }

    /// Your own profile as others see it: the card for name, age and the shown gender; the
    /// profile for bio and details; your photos in order.
    init(card: PersonCard, profile: Profile, photos: [Photo]) {
        name = card.displayName
        age = card.age
        gender = card.gender
        bio = profile.bio
        details = profile.details
        let ordered = photos.sorted { $0.position < $1.position }.map(\.url)
        self.photos = ordered.isEmpty ? [card.photoUrl].compactMap { $0 } : ordered
        reasons = []
        initials = card.initials
    }
}
