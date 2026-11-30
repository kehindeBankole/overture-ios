import Foundation

/// Edit Profile's working copy. Done sends only what differs from the saved profile.
nonisolated struct ProfileDraft: Equatable, Sendable {
    static let nameLimit = 50
    static let bioLimit = 500

    var displayName: String
    var gender: Gender?
    var showGenderOnProfile: Bool
    var interestedIn: Set<Gender>
    var bio: String

    init(_ profile: Profile) {
        displayName = profile.displayName ?? ""
        gender = profile.gender
        showGenderOnProfile = profile.showGenderOnProfile
        interestedIn = Set(profile.interestedIn)
        bio = profile.bio ?? ""
    }

    var trimmedName: String { displayName.trimmingCharacters(in: .whitespacesAndNewlines) }
    var trimmedBio: String { bio.trimmingCharacters(in: .whitespacesAndNewlines) }

    var isValid: Bool {
        (1...Self.nameLimit).contains(trimmedName.count)
            && gender != nil
            && !interestedIn.isEmpty
            && trimmedBio.count <= Self.bioLimit
    }

    /// The changed fields only. An empty bio clears it (the server stores text, not null).
    func patch(from saved: Profile) -> ProfilePatch {
        var patch = ProfilePatch()
        if trimmedName != (saved.displayName ?? "") { patch.displayName = trimmedName }
        if gender != saved.gender { patch.gender = gender }
        if showGenderOnProfile != saved.showGenderOnProfile { patch.showGenderOnProfile = showGenderOnProfile }
        let ordered = Gender.allCases.filter(interestedIn.contains)
        if Set(ordered) != Set(saved.interestedIn) { patch.interestedIn = ordered }
        if trimmedBio != (saved.bio ?? "") { patch.bio = trimmedBio }
        return patch
    }

    /// What My Profile flashes after saving this patch. Interested in is never shown.
    static func highlights(for patch: ProfilePatch) -> Set<ProfileField> {
        var fields: Set<ProfileField> = []
        if patch.displayName != nil { fields.insert(.name) }
        if patch.gender != nil || patch.showGenderOnProfile != nil { fields.insert(.gender) }
        if patch.bio != nil { fields.insert(.bio) }
        return fields
    }
}
