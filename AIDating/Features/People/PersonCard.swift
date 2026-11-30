import Foundation

/// Another person, as Discover, Matches, Saved and `GET /people/{id}` return them. Discover
/// cards and `/people` are full profiles (details, every photo, reasons); Matches and Saved
/// send the light card, so `details`, `photos` and `reasons` may be empty there.
/// Shows age, never the date of birth. `interestedIn` is never included.
nonisolated struct PersonCard: Decodable, Identifiable, Hashable, Sendable {
    let userId: String
    let displayName: String
    let age: Int
    /// nil when the person hid their gender: show nothing, not "unknown".
    let gender: Gender?
    let bio: String?
    /// Main photo (signed link, 1 hour).
    let photoUrl: URL?
    /// Every photo, main first (full profiles only).
    let photos: [URL]
    let details: ProfileDetails
    /// Up to 3 plain-language reasons (full profiles in Discovery/Agent mode); may be empty.
    let reasons: [String]

    var id: String { userId }

    init(
        userId: String, displayName: String, age: Int, gender: Gender?, bio: String?, photoUrl: URL?,
        photos: [URL] = [], details: ProfileDetails = .empty, reasons: [String] = []
    ) {
        self.userId = userId
        self.displayName = displayName
        self.age = age
        self.gender = gender
        self.bio = bio
        self.photoUrl = photoUrl
        self.photos = photos
        self.details = details
        self.reasons = reasons
    }

    private enum CodingKeys: String, CodingKey {
        case userId, displayName, age, gender, bio, photoUrl, photos, reasons
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        userId = try c.decode(String.self, forKey: .userId)
        displayName = try c.decode(String.self, forKey: .displayName)
        age = try c.decode(Int.self, forKey: .age)
        gender = try c.decodeIfPresent(Gender.self, forKey: .gender)
        bio = try c.decodeIfPresent(String.self, forKey: .bio)
        photoUrl = try c.decodeIfPresent(URL.self, forKey: .photoUrl)
        photos = try c.decodeIfPresent([URL].self, forKey: .photos) ?? []
        reasons = try c.decodeIfPresent([String].self, forKey: .reasons) ?? []
        // Details sit in the same object as the card fields.
        details = try ProfileDetails(from: decoder)
    }

    /// Main photo first, then the rest (light cards have only the main one).
    var allPhotos: [URL] {
        photos.isEmpty ? [photoUrl].compactMap { $0 } : photos
    }

    /// True when this is the light card (Matches, Saved): fetch `/people/{id}` for the rest.
    var isLight: Bool { photos.isEmpty && details == .empty }

    /// Up to two initials for the photo placeholder, e.g. "Bo" → "B", "Ada Obi" → "AO".
    var initials: String {
        displayName
            .split(separator: " ")
            .prefix(2)
            .compactMap(\.first)
            .map(String.init)
            .joined()
            .uppercased()
    }
}
