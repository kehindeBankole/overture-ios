/// Real `GET /discover` and `POST /discover/{userId}/like|pass`. Uses the authorized client.
nonisolated struct LiveDiscoverService: DiscoverService {
    let client: APIClient

    func fetchFeed() async throws -> DiscoverFeed {
        try await client.get("discover")
    }

    func resetPasses() async throws -> DiscoverFeed {
        try await client.post("discover/passes/reset")
    }

    func fetchLikes(before cursor: String?) async throws -> LikesPage {
        var path = "discover/likes?limit=30"
        if let cursor, let encoded = cursor.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
            path += "&before=\(encoded)"
        }
        return try await client.get(path)
    }

    func unlike(_ userId: String) async throws {
        let _: EmptyResponse = try await client.delete("discover/\(userId)/like")
    }

    func like(_ userId: String) async throws -> LikeResult {
        try await client.post("discover/\(userId)/like")
    }

    func pass(_ userId: String) async throws {
        let _: PassResult = try await client.post("discover/\(userId)/pass")
    }

    func save(_ userId: String) async throws {
        let _: PassResult = try await client.post("discover/\(userId)/save")
    }

    func unsave(_ userId: String) async throws {
        let _: EmptyResponse = try await client.delete("discover/\(userId)/save")
    }

    func fetchSaved() async throws -> SavedList {
        try await client.get("discover/saved")
    }
}

/// `POST /discover/{userId}/pass` and `/save` → `{ "ok": true }`.
private nonisolated struct PassResult: Decodable {
    let ok: Bool
}
