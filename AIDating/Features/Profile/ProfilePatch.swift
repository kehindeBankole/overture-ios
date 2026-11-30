/// `PATCH /me` body. Only non-nil fields are encoded; send only what changed.
nonisolated struct ProfilePatch: Encodable, Equatable, Sendable {
    var displayName: String?
    var dateOfBirth: String?
    /// ISO 3166-1 alpha-2; the server stores it uppercase.
    var country: String?
    var gender: Gender?
    var showGenderOnProfile: Bool?
    var interestedIn: [Gender]?
    var bio: String?

    var isEmpty: Bool { self == ProfilePatch() }
}
