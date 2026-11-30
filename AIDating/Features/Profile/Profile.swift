import Foundation

/// `GET /profiles/me`. Fields are nullable while `status == .draft`.
nonisolated struct Profile: Decodable, Equatable, Sendable {
    enum Status: String, Decodable, Sendable {
        case draft, complete
    }

    var status: Status
    var displayName: String?
    /// "YYYY-MM-DD"
    var dateOfBirth: String?
    var dateOfBirthLocked: Bool
    /// ISO 3166-1 alpha-2, uppercase (e.g. "NG"). Set at sign-up; editable.
    var country: String?
    var gender: Gender?
    var showGenderOnProfile: Bool
    var interestedIn: [Gender]
    var bio: String?
    /// Optional details: Looking for, Basics, Habits, Interests, Prompts.
    var details: ProfileDetails = .empty

    static let empty = Profile(
        status: .draft, displayName: nil, dateOfBirth: nil, dateOfBirthLocked: false, country: nil,
        gender: nil, showGenderOnProfile: true, interestedIn: [], bio: nil
    )

    private enum CodingKeys: String, CodingKey {
        case status, displayName, dateOfBirth, dateOfBirthLocked, country, gender, showGenderOnProfile, interestedIn, bio
    }

    init(status: Status, displayName: String?, dateOfBirth: String?, dateOfBirthLocked: Bool, country: String? = nil,
         gender: Gender?, showGenderOnProfile: Bool, interestedIn: [Gender], bio: String?) {
        self.status = status
        self.displayName = displayName
        self.dateOfBirth = dateOfBirth
        self.dateOfBirthLocked = dateOfBirthLocked
        self.country = country
        self.gender = gender
        self.showGenderOnProfile = showGenderOnProfile
        self.interestedIn = interestedIn
        self.bio = bio
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        status = try c.decode(Status.self, forKey: .status)
        displayName = try c.decodeIfPresent(String.self, forKey: .displayName)
        dateOfBirth = try c.decodeIfPresent(String.self, forKey: .dateOfBirth)
        dateOfBirthLocked = try c.decodeIfPresent(Bool.self, forKey: .dateOfBirthLocked) ?? false
        country = try c.decodeIfPresent(String.self, forKey: .country)
        gender = try c.decodeIfPresent(Gender.self, forKey: .gender)
        showGenderOnProfile = try c.decodeIfPresent(Bool.self, forKey: .showGenderOnProfile) ?? true
        interestedIn = try c.decodeIfPresent([Gender].self, forKey: .interestedIn) ?? []
        bio = try c.decodeIfPresent(String.self, forKey: .bio)
        details = try ProfileDetails(from: decoder)
    }
}
