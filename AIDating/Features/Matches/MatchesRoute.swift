/// Screens pushed in the Matches tab.
enum MatchesRoute: Hashable {
    /// The new-match intro until there are messages, then the chat.
    case chat(Match)
    /// From the chat header or its "…" menu.
    case profile(PersonCard)
    case likes
    /// A profile from Your likes, with Unlike.
    case likedProfile(LikedPerson)
}
