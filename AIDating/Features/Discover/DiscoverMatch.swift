/// A mutual like: drives the "It's a match" full-screen cover.
nonisolated struct DiscoverMatch: Identifiable, Hashable, Sendable {
    let matchId: String
    let person: PersonCard

    var id: String { matchId }
}
