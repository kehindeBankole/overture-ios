/// Screens pushed in the Discover tab's stack (so the tab bar stays).
enum DiscoverRoute: Hashable {
    /// Full profile from the Discover photo: Pass / Save / Like.
    case profile(PersonCard)
    case saved
    /// Full profile from a Saved tile: Pass / Like, and "Remove from saved" in the bar.
    case savedProfile(SavedPerson)
}
