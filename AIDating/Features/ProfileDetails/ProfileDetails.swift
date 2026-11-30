import Foundation

/// The optional profile details, on `GET /me` → `profile` and on full person
/// profiles. Every field is optional: nil or [] means "not answered", and the section hides.
/// Values are keys from `GET /profile-options`; show their labels, never the keys.
nonisolated struct ProfileDetails: Codable, Hashable, Sendable {
    var relationshipGoal: String?
    var heightCm: Int?
    var jobTitle: String?
    var education: String?
    var hometown: String?
    /// What the person typed (e.g. "Yaba, Lagos"), never a GPS location.
    var area: String?
    var languages: [String] = []
    var religion: String?
    var drinking: String?
    var smoking: String?
    var hasChildren: String?
    var familyPlans: String?
    var interests: [String] = []
    var prompts: [PromptAnswer] = []

    static let empty = ProfileDetails()

    init() {}

    private enum CodingKeys: String, CodingKey {
        case relationshipGoal, heightCm, jobTitle, education, hometown, area, languages, religion
        case drinking, smoking, hasChildren, familyPlans, interests, prompts
    }

    /// Lenient: details sit in the same object as the rest of the profile, and any field may
    /// be missing (older servers) or null.
    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        relationshipGoal = try c.decodeIfPresent(String.self, forKey: .relationshipGoal)
        heightCm = try c.decodeIfPresent(Int.self, forKey: .heightCm)
        jobTitle = try c.decodeIfPresent(String.self, forKey: .jobTitle)
        education = try c.decodeIfPresent(String.self, forKey: .education)
        hometown = try c.decodeIfPresent(String.self, forKey: .hometown)
        area = try c.decodeIfPresent(String.self, forKey: .area)
        languages = try c.decodeIfPresent([String].self, forKey: .languages) ?? []
        religion = try c.decodeIfPresent(String.self, forKey: .religion)
        drinking = try c.decodeIfPresent(String.self, forKey: .drinking)
        smoking = try c.decodeIfPresent(String.self, forKey: .smoking)
        hasChildren = try c.decodeIfPresent(String.self, forKey: .hasChildren)
        familyPlans = try c.decodeIfPresent(String.self, forKey: .familyPlans)
        interests = try c.decodeIfPresent([String].self, forKey: .interests) ?? []
        prompts = try c.decodeIfPresent([PromptAnswer].self, forKey: .prompts) ?? []
    }

    /// Text fields come back as "" sometimes; treat blank as not answered.
    static func present(_ text: String?) -> String? {
        guard let text = text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
        return text
    }
}

/// One answered prompt: which question (`promptId`, a key) and the answer (≤ 200).
nonisolated struct PromptAnswer: Codable, Hashable, Sendable {
    let promptId: String
    let answer: String
}
