/// `POST /discover/{userId}/like`. `matched` true opens "It's a match" straight away.
nonisolated struct LikeResult: Decodable, Equatable, Sendable {
    let matched: Bool
    let matchId: String?

    init(matched: Bool, matchId: String? = nil) {
        self.matched = matched
        self.matchId = matchId
    }
}
