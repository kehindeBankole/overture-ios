/// `GET /profile-options`: every choice the detail pickers offer, with labels, and the limits.
/// The API sends and accepts keys only; labels are for display. Cached for the launch.
nonisolated struct ProfileOptions: Decodable, Sendable, Equatable {
    nonisolated struct Option: Decodable, Hashable, Sendable, Identifiable {
        let key: String
        let label: String
        var id: String { key }
    }

    nonisolated struct Limits: Decodable, Sendable, Equatable {
        let heightMinCm: Int
        let heightMaxCm: Int
        let textMax: Int
        let languagesMax: Int
        let interestsMax: Int
        let promptsMax: Int
        let promptAnswerMax: Int
    }

    let relationshipGoals: [Option]
    let religions: [Option]
    let drinking: [Option]
    let smoking: [Option]
    let hasChildren: [Option]
    let familyPlans: [Option]
    let languages: [Option]
    let interests: [Option]
    let prompts: [Option]
    let limits: Limits

    /// The label for `key` in `list`, or nil for an unknown key (shown as nothing).
    static func label(_ key: String?, in list: [Option]) -> String? {
        guard let key else { return nil }
        return list.first { $0.key == key }?.label
    }

    func labels(_ keys: [String], in list: [Option]) -> [String] {
        keys.compactMap { Self.label($0, in: list) }
    }
}
