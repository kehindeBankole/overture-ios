import Foundation

/// `GET /home`: everything Home shows, from existing data.
nonisolated struct HomeData: Decodable, Sendable {
    nonisolated struct UnreadConversations: Decodable, Sendable {
        let count: Int
        /// Up to 3, newest first.
        let latest: [ConversationsResponse.Conversation]

        init(count: Int, latest: [ConversationsResponse.Conversation]) {
            self.count = count
            self.latest = latest
        }
    }

    let displayName: String
    let mode: DatingMode?
    /// A count only, never who.
    let likesYouCount: Int
    /// Up to 10.
    let newMatches: [ConversationsResponse.NewMatch]
    let unreadConversations: UnreadConversations
    let savedCount: Int
    /// In priority order; the nudge shows the first.
    let profileGaps: [ProfileGap]
    let unreadNotifications: Int

    private enum CodingKeys: String, CodingKey {
        case displayName, mode, likesYouCount, newMatches, unreadConversations, savedCount, profileGaps, unreadNotifications
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        displayName = try c.decode(String.self, forKey: .displayName)
        mode = try? c.decodeIfPresent(DatingMode.self, forKey: .mode)
        likesYouCount = try c.decodeIfPresent(Int.self, forKey: .likesYouCount) ?? 0
        newMatches = try c.decodeIfPresent([ConversationsResponse.NewMatch].self, forKey: .newMatches) ?? []
        unreadConversations = try c.decodeIfPresent(UnreadConversations.self, forKey: .unreadConversations)
            ?? UnreadConversations(count: 0, latest: [])
        savedCount = try c.decodeIfPresent(Int.self, forKey: .savedCount) ?? 0
        profileGaps = (try c.decodeIfPresent([String].self, forKey: .profileGaps) ?? []).compactMap(ProfileGap.init(rawValue:))
        unreadNotifications = try c.decodeIfPresent(Int.self, forKey: .unreadNotifications) ?? 0
    }

    /// Nothing to show yet.
    var isNewUser: Bool {
        likesYouCount == 0 && newMatches.isEmpty && unreadConversations.count == 0
    }
}

/// What the profile nudge asks for, in priority order.
nonisolated enum ProfileGap: String, Sendable {
    case prompts, interests, basics
}
