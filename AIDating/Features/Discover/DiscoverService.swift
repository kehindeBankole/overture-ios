/// Discover API. Live: `LiveDiscoverService`. Test double: `MockDiscoverService` (test target).
/// Like and pass are safe to retry: deciding twice gives the same result.
nonisolated protocol DiscoverService: Sendable {
    /// Up to 10 cards, best first. People you liked or passed drop out, so fetching again pages.
    /// 403 ONBOARDING_INCOMPLETE if setup isn't done.
    func fetchFeed() async throws -> DiscoverFeed
    /// Brings everyone you passed back into the feed; returns the refreshed first page
    /// (`passedCount` is 0 after it). Liked, saved and matched people never come back.
    func resetPasses() async throws -> DiscoverFeed
    /// My likes that haven't matched yet, newest first, 30 per page.
    func fetchLikes(before cursor: String?) async throws -> LikesPage
    /// Unlike: becomes a pass (hidden 30 days, then in passedCount). The other person is never
    /// told. 409 ALREADY_MATCHED if they liked back first; 404 if there was no pending like.
    func unlike(_ userId: String) async throws
    /// 404 NOT_FOUND if the person is no longer available.
    func like(_ userId: String) async throws -> LikeResult
    /// 404 NOT_FOUND if the person is no longer available.
    func pass(_ userId: String) async throws
    /// Moves the person from the feed to Saved (private, safe to repeat).
    /// 404 NOT_FOUND, 409 SAVED_LIMIT_REACHED (50 saved).
    func save(_ userId: String) async throws
    /// Removes the person from Saved; they return to the feed.
    func unsave(_ userId: String) async throws
    /// Saved people, newest first, and the limit (50).
    func fetchSaved() async throws -> SavedList
}
