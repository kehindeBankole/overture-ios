/// `GET /discover/saved`: newest first, never paged, so `saved.count` is the true count.
nonisolated struct SavedList: Decodable, Sendable {
    let limit: Int
    let saved: [SavedPerson]

    init(limit: Int, saved: [SavedPerson]) {
        self.limit = limit
        self.saved = saved
    }
}
